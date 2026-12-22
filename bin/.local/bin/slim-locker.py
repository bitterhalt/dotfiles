#!/usr/bin/python3

import ctypes
import os
import signal
import sys

signal.signal(signal.SIGINT, signal.SIG_DFL)
ctypes.CDLL(None).prctl(15, b"slimlocker", 0, 0, 0)

CONFIG = os.path.expanduser("~/.config/quickshell/lock.qml")

lib = ctypes.CDLL("libdux-qt-runtime.so.0")
lib.dqr_main.argtypes = [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)]
lib.dqr_main.restype = ctypes.c_int

# argv[0] first, then the hardcoded path, then any extra arguments you pass
args_in = [sys.argv[0], "-p", CONFIG] + sys.argv[1:]

args = [arg.encode() for arg in args_in]
argv = (ctypes.c_char_p * (len(args) + 1))(*args, None)
sys.exit(lib.dqr_main(len(args), argv))
