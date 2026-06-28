-- ================================================================
-- FILE : fft_wiring_pkg.vhd
-- DESC : Algorithmic bit-reversal for a radix-2 DIT FFT.
--
--  This package provides a single function:
--
--      bit_reverse(idx, n_bits) -> integer
--
--  It returns the bit-reversed value of `idx` over `n_bits` bits.
--  Works for any FFT size that is a power of 2; the caller
--  passes log2(N_POINTS) as `n_bits`.
--
--  Example for N = 8 (n_bits = 3):
--      bit_reverse(0, 3) = 0   (000 -> 000)
--      bit_reverse(1, 3) = 4   (001 -> 100)
--      bit_reverse(2, 3) = 2   (010 -> 010)
--      bit_reverse(3, 3) = 6   (011 -> 110)
--      bit_reverse(4, 3) = 1   (100 -> 001)
--      bit_reverse(5, 3) = 5   (101 -> 101)
--      bit_reverse(6, 3) = 3   (110 -> 011)
--      bit_reverse(7, 3) = 7   (111 -> 111)
--
--  Usage in TOPmain:
--
--      for i in 0 to N_POINTS-1 generate
--          out_array( bit_reverse(i, N_BITS) ) <= in_array(i);
--      end generate;
-- ================================================================
 
library ieee;
use ieee.std_logic_1164.all;
 
package fft_wiring_pkg is
 
    function bit_reverse(idx : integer; n_bits : integer) return integer;
 
end package fft_wiring_pkg;
 
 
package body fft_wiring_pkg is
 
    --------------------------------------------------------------------
    -- bit_reverse
    --
    -- Shift the input value bit by bit into the result, low bit first.
    -- After n_bits iterations the result holds the reversed pattern.
    --------------------------------------------------------------------
    function bit_reverse(idx : integer; n_bits : integer) return integer is
        variable src : integer := idx;
        variable res : integer := 0;
    begin
        for i in 0 to n_bits-1 loop
            res := res * 2 + (src mod 2);
            src := src / 2;
        end loop;
        return res;
    end function;
 
end package body fft_wiring_pkg;
