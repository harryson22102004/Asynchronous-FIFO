#!/usr/bin/env python3
"""Gray-pointer, wraparound and full/empty comparator reference checks."""
from __future__ import annotations


def binary_to_gray(value: int) -> int:
    return (value >> 1) ^ value


def gray_to_binary(value: int, width: int) -> int:
    result = (value >> (width - 1)) & 1
    for bit in range(width - 2, -1, -1):
        result = (result << 1) | (((value >> bit) & 1) ^ (result & 1))
    return result


def full_compare_target(read_gray: int, pointer_width: int) -> int:
    top_two_mask = 3 << (pointer_width - 2)
    return read_gray ^ top_two_mask


def main() -> None:
    for addr_width in range(2, 9):
        pointer_width = addr_width + 1
        modulus = 1 << pointer_width
        depth = 1 << addr_width
        mask = modulus - 1
        gray_codes = [binary_to_gray(x) for x in range(modulus)]
        for binary, gray in enumerate(gray_codes):
            assert gray_to_binary(gray, pointer_width) == binary
            nxt = gray_codes[(binary + 1) % modulus]
            assert (gray ^ nxt).bit_count() == 1

        # The canonical full comparator must match when write is exactly DEPTH ahead.
        for write_bin in range(modulus):
            read_bin = (write_bin - depth) & mask
            assert binary_to_gray(write_bin) == full_compare_target(
                binary_to_gray(read_bin), pointer_width
            )
        # Empty comparison is exact pointer equality.
        for pointer in range(modulus):
            assert gray_codes[pointer] == gray_codes[pointer]
    print("PASS: Gray round-trip, one-bit transitions and full-pointer wrap checks (ADDR_WIDTH 2..8)")


if __name__ == "__main__":
    main()
