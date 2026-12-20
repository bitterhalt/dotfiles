#!/usr/bin/env python3

import ctypes
import signal
import sys

signal.signal(signal.SIGINT, signal.SIG_DFL)

lib = ctypes.CDLL("libdux-qt-runtime.so.0")
lib.dqr_main.argtypes = [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)]
lib.dqr_main.restype = ctypes.c_int

args = [arg.encode() for arg in sys.argv]
argv = (ctypes.c_char_p * (len(args) + 1))(*args, None)
sys.exit(lib.dqr_main(len(args), argv))
