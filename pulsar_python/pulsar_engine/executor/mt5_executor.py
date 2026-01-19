"""
Thin execution layer to MetaTrader5.
Python controls logic, MT5 executes orders.
"""

import MetaTrader5 as mt5
import time

class MT5Executor:
    def __init__(self, symbol, lot=0.1, magic=20711):
        self.symbol = symbol
        self.lot = lot
        self.magic = magic

    def buy(self, sl=None, tp=None):
        request = {
            "action": mt5.TRADE_ACTION_DEAL,
            "symbol": self.symbol,
            "volume": self.lot,
            "type": mt5.ORDER_TYPE_BUY,
            "magic": self.magic,
            "sl": sl,
            "tp": tp,
        }
        return mt5.order_send(request)

    def sell(self, sl=None, tp=None):
        request = {
            "action": mt5.TRADE_ACTION_DEAL,
            "symbol": self.symbol,
            "volume": self.lot,
            "type": mt5.ORDER_TYPE_SELL,
            "magic": self.magic,
            "sl": sl,
            "tp": tp,
        }
        return mt5.order_send(request)

    def modify(self, ticket, sl=None, tp=None):
        request = {
            "action": mt5.TRADE_ACTION_SLTP,
            "position": ticket,
            "sl": sl,
            "tp": tp
        }
        return mt5.order_send(request)
