"""Offline logic checks for the GHOST SMC baseline. NOT MT5 or market-data tests.
Run: python3 -m unittest discover -s smc_ea/tests -v
"""
import unittest
from dataclasses import dataclass

@dataclass(frozen=True)
class Bar:
    high: float
    low: float
    close: float

def detect_sweep(closed, history):
    """History only contains older, fully closed bars."""
    high=max(b.high for b in history)
    low=min(b.low for b in history)
    buy=closed.high>high and closed.close<high
    sell=closed.low<low and closed.close>low
    return -1 if buy and not sell else (1 if sell and not buy else 0)

def fvg(bars, direction):
    """Three closed bars chronological oldest -> newest."""
    oldest, _middle, newest=bars
    return newest.low>oldest.high if direction==1 else newest.high<oldest.low

def within_session(hour, start, end):
    return True if start==end else (start<=hour<end if start<end else hour>=start or hour<end)

def daily_risk_allowed(equity, day_start, limit_percent):
    return day_start>0 and equity>day_start*(1-limit_percent/100)

class SMCLogicTests(unittest.TestCase):
    def setUp(self):
        self.history=[Bar(100,90,95),Bar(99,91,95),Bar(98,92,95)]
    def test_buy_side_sweep(self):
        self.assertEqual(detect_sweep(Bar(102,94,99),self.history),-1)
    def test_sell_side_sweep(self):
        self.assertEqual(detect_sweep(Bar(97,88,91),self.history),1)
    def test_no_sweep(self):
        self.assertEqual(detect_sweep(Bar(98,92,95),self.history),0)
    def test_ambiguous_two_sided_sweep(self):
        self.assertEqual(detect_sweep(Bar(105,85,95),self.history),0)
    def test_bullish_fvg(self):
        self.assertTrue(fvg([Bar(100,90,95),Bar(104,96,101),Bar(110,101,107)],1))
        self.assertFalse(fvg([Bar(100,90,95),Bar(104,96,101),Bar(110,99,107)],1))
    def test_bearish_fvg(self):
        self.assertTrue(fvg([Bar(105,100,103),Bar(102,96,97),Bar(98,91,93)],-1))
    def test_session_boundary(self):
        self.assertTrue(within_session(14,14,19))
        self.assertFalse(within_session(19,14,19))
        self.assertTrue(within_session(23,22,3))
        self.assertTrue(within_session(2,22,3))
    def test_daily_equity_limit(self):
        self.assertTrue(daily_risk_allowed(9950,10000,1.5))
        self.assertFalse(daily_risk_allowed(9850,10000,1.5))
        self.assertFalse(daily_risk_allowed(9700,10000,1.5))

if __name__=="__main__":
    unittest.main()
