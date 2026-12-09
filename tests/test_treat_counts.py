# SPDX-License-Identifier: MPL-2.0
"""Regression checks for the exact uint256 treat-count arithmetic contract model."""
import unittest

MAX_UINT256 = (1 << 256) - 1


def add_treats(balance: int, reward: int) -> int:
    if not 0 <= balance <= MAX_UINT256 or not 0 <= reward <= MAX_UINT256:
        raise OverflowError("outside uint256")
    result = balance + reward
    if result > MAX_UINT256:
        raise OverflowError("uint256 addition overflow")
    return result


class TreatCountTests(unittest.TestCase):
    def test_zero_balance_and_zero_reward(self):
        self.assertEqual(add_treats(0, 0), 0)

    def test_single_treat_at_large_balance(self):
        self.assertEqual(add_treats(10**9, 1), 1_000_000_001)

    def test_maximum_and_overflow(self):
        self.assertEqual(add_treats(MAX_UINT256 - 1, 1), MAX_UINT256)
        with self.assertRaises(OverflowError):
            add_treats(MAX_UINT256, 1)

    def test_round_trip_exactness_and_old_encoding_regression(self):
        for value in (0, 1, 100, 10**9, MAX_UINT256):
            self.assertEqual(int(str(value)), value)
        # The previous logarithmic approximation produced about 1,000,000,160
        # for 1,000,000,000; exact storage must preserve this value unchanged.
        self.assertEqual(add_treats(0, 1_000_000_000), 1_000_000_000)


if __name__ == "__main__":
    unittest.main()
