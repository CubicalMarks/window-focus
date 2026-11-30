#!/bin/bash

mkdir -p build
swiftc -O window-focus.swift \
    -o ./build/window-focus \
