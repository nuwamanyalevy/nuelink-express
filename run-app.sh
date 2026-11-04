#!/bin/bash
cd ~/Desktop/NueLink/app
GDK_BACKEND=x11 ./build/linux/x64/debug/bundle/app || GDK_BACKEND=wayland ./build/linux/x64/debug/bundle/app
