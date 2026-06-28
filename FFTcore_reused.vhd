library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.twiddle_pkg.all;

entity FFTcore_reused is
    generic (
        DATA_WIDTH : integer;
        N_POINTS   : integer;
        FRAC_WIDTH : integer
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        start    : in  std_logic;
        done     : out std_logic;
        data_in  : in  std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
        data_out : out std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0)
    );
end entity FFTcore_reused;

architecture Behavioral of FFTcore_reused is

    function clog2(n : integer) return integer is
        variable tmp : integer := n;
        variable res : integer := 0;
    begin
        while tmp > 1 loop
            tmp := tmp / 2;
            res := res + 1;
        end loop;
        return res;
    end function;

    constant N_STAGES     : integer := clog2(N_POINTS);
    constant N_DFT_STAGES : integer := N_STAGES - 1;

    type bf_out_array_t is array (0 to N_POINTS/2 - 1)
        of std_logic_vector(2*DATA_WIDTH-1 downto 0);

    signal data_reg    : std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
    signal bf_result   : std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
    signal bf_out_s    : bf_out_array_t;
    signal dft_in      : std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
    signal dft_out     : std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
    signal stage_idx   : integer range 1 to 30 := 1;

    type state_t is (IDLE, RUN_BFLY, RUN_DFT, FINISH);
    signal state : state_t := IDLE;

begin

    gen_stage0 : for j in 0 to N_POINTS/2 - 1 generate
    begin
        U_BFLY : entity work.Butterfly
            generic map (
                DATA_WIDTH => DATA_WIDTH
            )
            port map (
                complex_a_in => data_reg((2*j+1)*DATA_WIDTH-1 downto (2*j)*DATA_WIDTH),
                complex_b_in => data_reg((2*j+2)*DATA_WIDTH-1 downto (2*j+1)*DATA_WIDTH),
                data_out     => bf_out_s(j)
            );

        bf_result((2*j+1)*DATA_WIDTH-1 downto (2*j)*DATA_WIDTH)
            <= bf_out_s(j)(DATA_WIDTH-1 downto 0);

        bf_result((2*j+2)*DATA_WIDTH-1 downto (2*j+1)*DATA_WIDTH)
            <= bf_out_s(j)(2*DATA_WIDTH-1 downto DATA_WIDTH);
    end generate gen_stage0;

    dft_in <= data_reg;

    U_DFT_STAGE : entity work.FFTstage_reused
        generic map (
            DATA_WIDTH => DATA_WIDTH,
            N_POINTS   => N_POINTS,
            FRAC_WIDTH => FRAC_WIDTH
        )
        port map (
            stage_index => stage_idx,
            stage_in    => dft_in,
            stage_out   => dft_out
        );

    proc_fsm : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state     <= IDLE;
                stage_idx <= 1;
                done      <= '0';
                data_reg  <= (others => '0');
                data_out  <= (others => '0');
            else
                done <= '0';

                case state is

                    when IDLE =>
                        if start = '1' then
                            data_reg  <= data_in;
                            stage_idx <= 1;
                            state     <= RUN_BFLY;
                        end if;

                    when RUN_BFLY =>
                        data_reg <= bf_result;
                        state    <= RUN_DFT;

                    when RUN_DFT =>
                        data_reg <= dft_out;
                        if stage_idx = N_DFT_STAGES then
                            state <= FINISH;
                        else
                            stage_idx <= stage_idx + 1;
                        end if;

                    when FINISH =>
                        data_out <= data_reg;
                        done     <= '1';
                        state    <= IDLE;

                end case;
            end if;
        end if;
    end process;

end architecture Behavioral;
