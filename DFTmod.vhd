library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.twiddle_pkg.all;

entity DFTmod is
    generic (
        DATA_WIDTH : integer;
        FRAC_WIDTH : integer
    );
    port (
        complex_a_in : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        complex_b_in : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        k_in         : in  integer range 0 to NUM_TWIDDLE-1;
        sum_out      : out std_logic_vector(DATA_WIDTH-1 downto 0);
        res_out      : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end DFTmod;

architecture Behavioral of DFTmod is

    constant HALF_WIDTH : integer := DATA_WIDTH / 2;
    constant COEFF_W    : integer := 18;
    constant SUMB_W     : integer := HALF_WIDTH + 1;
    constant SUMW_W     : integer := COEFF_W + 1;
    constant PROD_W     : integer := SUMW_W + SUMB_W + 1;

    function sat(v : signed; w : integer) return std_logic_vector is
        variable hi  : integer := 2**(w-1) - 1;
        variable lo  : integer := -2**(w-1);
        variable iv  : integer;
    begin
        iv := to_integer(v);
        if iv > hi then
            return std_logic_vector(to_signed(hi, w));
        elsif iv < lo then
            return std_logic_vector(to_signed(lo, w));
        else
            return std_logic_vector(to_signed(iv, w));
        end if;
    end function;

begin

    process(complex_a_in, complex_b_in, k_in)
        variable a_re, a_im : signed(HALF_WIDTH-1 downto 0);
        variable b_re, b_im : signed(HALF_WIDTH-1 downto 0);
        variable w_re, w_im : signed(COEFF_W-1 downto 0);
        variable k1, k2, k3 : signed(PROD_W-1 downto 0);
        variable wb_re, wb_im : signed(PROD_W-1 downto 0);
        variable y0_re, y0_im, y1_re, y1_im : signed(HALF_WIDTH downto 0);
    begin
        a_re := signed(complex_a_in(HALF_WIDTH-1 downto 0));
        a_im := signed(complex_a_in(DATA_WIDTH-1 downto HALF_WIDTH));
        b_re := signed(complex_b_in(HALF_WIDTH-1 downto 0));
        b_im := signed(complex_b_in(DATA_WIDTH-1 downto HALF_WIDTH));

        w_re := to_signed(TWIDDLE_RE(k_in), COEFF_W);
        w_im := to_signed(TWIDDLE_IM(k_in), COEFF_W);

        k1 := resize(w_re * (resize(b_re, SUMB_W) + resize(b_im, SUMB_W)), PROD_W);
        k2 := resize(b_im * (resize(w_re, SUMW_W) + resize(w_im, SUMW_W)), PROD_W);
        k3 := resize(b_re * (resize(w_im, SUMW_W) - resize(w_re, SUMW_W)), PROD_W);

        wb_re := (k1 - k2) / (2**FRAC_WIDTH);
        wb_im := (k1 + k3) / (2**FRAC_WIDTH);

        y0_re := resize((resize(a_re, PROD_W) + wb_re) / 2, HALF_WIDTH+1);
        y0_im := resize((resize(a_im, PROD_W) + wb_im) / 2, HALF_WIDTH+1);
        y1_re := resize((resize(a_re, PROD_W) - wb_re) / 2, HALF_WIDTH+1);
        y1_im := resize((resize(a_im, PROD_W) - wb_im) / 2, HALF_WIDTH+1);

        sum_out(HALF_WIDTH-1 downto 0)          <= sat(y0_re, HALF_WIDTH);
        sum_out(DATA_WIDTH-1 downto HALF_WIDTH) <= sat(y0_im, HALF_WIDTH);
        res_out(HALF_WIDTH-1 downto 0)          <= sat(y1_re, HALF_WIDTH);
        res_out(DATA_WIDTH-1 downto HALF_WIDTH) <= sat(y1_im, HALF_WIDTH);
    end process;

end Behavioral;