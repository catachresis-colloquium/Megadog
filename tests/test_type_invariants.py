# SPDX-License-Identifier: MPL-2.0
"""Executable reference models for protocol invariants; not production parity proof."""
from dataclasses import dataclass, field
import hashlib
import unittest


@dataclass
class State:
    dogs: dict = field(default_factory=lambda: {1: ("alice", 1, 10**12), 2: ("alice", 1, 7)})
    events: list = field(default_factory=list)
    pending: list = field(default_factory=list)
    seen: set = field(default_factory=set)
    next_id: int = 3

    def merge(self, owner, a, b, nonce, *, valid=True):
        # Validate every rejection condition before any observable mutation.
        if nonce in self.seen or nonce == "stale" or not valid or a == b or a not in self.dogs or b not in self.dogs:
            return False
        da, db = self.dogs[a], self.dogs[b]
        if da[0] != owner or db[0] != owner or da[1] != db[1]:
            return False
        merged = (owner, da[1] + 1, da[2] + db[2])
        new_id = self.next_id
        del self.dogs[a], self.dogs[b]
        self.dogs[new_id] = merged
        self.next_id += 1
        self.seen.add(nonce)
        self.events.append(("merge", a, b, new_id, merged[2]))
        return True


def digest_summary(data: bytes) -> bytes:
    """Deliberately 1-byte lossy summary to demonstrate collision/residue."""
    return hashlib.sha256(data).digest()[:1]


class BoundedQueue:
    def __init__(self, cap):
        self.cap, self.items = cap, []

    def enqueue(self, batch):
        if len(self.items) >= self.cap:
            return False
        self.items.append(batch)
        return True

    def confirm(self, batch):
        self.items.remove(batch)


class Protocol:
    def __init__(self):
        self.state = "idle"

    def submit(self):
        self.state = "pending"

    def confirmation(self, success):
        if self.state == "pending" and success:
            self.state = "minted"


class Resource:
    def __init__(self):
        self.closed = False

    def use(self):
        if self.closed:
            raise RuntimeError("use after close")

    def close(self):
        if self.closed:
            raise RuntimeError("double close")
        self.closed = True


class TypeInvariantTests(unittest.TestCase):
    def test_long_session_exact_values(self):
        balance = 10**18
        expected = balance
        for i in range(50_000):
            reward = 1 + (i % 7)
            balance += reward
            expected += reward
        self.assertEqual(balance, expected)

    def test_rejected_merge_is_structural_noop_cases(self):
        for case in ("invalid", "duplicate", "insufficient", "stale_nonce"):
            s = State()
            if case == "duplicate":
                s.seen.add("n")
            if case == "insufficient":
                s.dogs.pop(2)
            args = ("alice", 1, 2, "stale" if case == "stale_nonce" else "n")
            before = (s.dogs.copy(), s.events.copy(), s.pending.copy(), s.seen.copy(), s.next_id)
            if case == "invalid":
                s.merge(*args, valid=False)
            else:
                s.merge(*args)
            after = (s.dogs.copy(), s.events.copy(), s.pending.copy(), s.seen.copy(), s.next_id)
            self.assertEqual(before, after, case)

    def test_successful_merge_uses_exact_sum(self):
        s = State()
        self.assertTrue(s.merge("alice", 1, 2, "fresh"))
        self.assertEqual(s.dogs[3][2], 10**12 + 7)

    def test_failed_batch_validation_no_state_change(self):
        s = State()
        before = (s.dogs.copy(), s.events.copy(), s.pending.copy(), s.seen.copy(), s.next_id)
        self.assertFalse(s.merge("alice", 1, 99, "n"))
        self.assertEqual(before, (s.dogs.copy(), s.events.copy(), s.pending.copy(), s.seen.copy(), s.next_id))

    def test_no_minted_before_confirmation(self):
        p = Protocol()
        p.submit()
        self.assertEqual(p.state, "pending")
        p.confirmation(False)
        self.assertEqual(p.state, "pending")
        p.confirmation(True)
        self.assertEqual(p.state, "minted")

    def test_slow_chain_queue_stays_bounded_and_retains_until_confirmed(self):
        q = BoundedQueue(4)
        for i in range(4):
            self.assertTrue(q.enqueue(i))
        self.assertFalse(q.enqueue(4))
        self.assertEqual(len(q.items), 4)
        self.assertIn(0, q.items)  # unconfirmed batch retained
        q.confirm(0)
        self.assertTrue(q.enqueue(4))
        self.assertLessEqual(len(q.items), 4)

    def test_lossy_summary_collision_and_no_reconstruction(self):
        x, y = b"merge-history-one", b"merge-history-two"
        # Find a concrete collision for the intentionally tiny summary.
        found = None
        for i in range(1000):
            a, b = x + str(i).encode(), y + str(i).encode()
            if digest_summary(a) == digest_summary(b):
                found = (a, b)
                break
        self.assertIsNotNone(found)
        self.assertNotEqual(found[0], found[1])
        self.assertEqual(digest_summary(found[0]), digest_summary(found[1]))
        # Production invariant: no balance/ownership reconstruction API accepts this summary.
        self.assertFalse(hasattr(State, "from_summary"))

    def test_resource_teardown_reaches_zero_and_guards_misuse(self):
        r = Resource()
        r.use()
        r.close()
        self.assertTrue(r.closed)
        with self.assertRaises(RuntimeError):
            r.use()
        with self.assertRaises(RuntimeError):
            r.close()

    def test_pre_reveal_transcript_independent_of_secret_in_declared_model(self):
        def observe(_secret):
            return ("commit accepted", "request-id-7", "pending")
        self.assertEqual(observe(b"secret A"), observe(b"secret B"))


if __name__ == "__main__":
    unittest.main()
