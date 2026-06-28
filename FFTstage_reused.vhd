library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.twiddle_pkg.all;

entity FFTstage_reused is
    generic (
        DATA_WIDTH : integer;
        N_POINTS   : integer;
        FRAC_WIDTH : integer
    );
    port (
        stage_index : in  integer range 1 to 30;
        stage_in    : in  std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);
        stage_out   : out std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0)
    );
end entity FFTstage_reused;

architecture Behavioral of FFTstage_reused is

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

    function pow2(n : integer) return integer is
        variable r : integer := 1;
    begin
        for i in 1 to n loop
            r := r * 2;
        end loop;
        return r;
    end function;

    constant N_DFTMODS    : integer := N_POINTS / 2;
    constant N_STAGES     : integer := clog2(N_POINTS);
    constant MAX_STAGEIDX : integer := N_STAGES - 1;

    type slv_lane_t is array (0 to N_DFTMODS-1)
        of std_logic_vector(DATA_WIDTH-1 downto 0);
    type k_lane_t is array (0 to N_DFTMODS-1) of integer range 0 to NUM_TWIDDLE-1;

    type lane_per_stage_t is array (1 to MAX_STAGEIDX) of slv_lane_t;
    type k_per_stage_t    is array (1 to MAX_STAGEIDX) of k_lane_t;
    type bus_per_stage_t  is array (1 to MAX_STAGEIDX)
        of std_logic_vector(N_POINTS*DATA_WIDTH-1 downto 0);

    signal a_in_s : lane_per_stage_t;
    signal b_in_s : lane_per_stage_t;
    signal k_s    : k_per_stage_t;

    signal sel_a_in : slv_lane_t;
    signal sel_b_in : slv_lane_t;
    signal sel_k    : k_lane_t;

    signal lane_sum : slv_lane_t;
    signal lane_res : slv_lane_t;

    signal out_s : bus_per_stage_t;

begin

    gen_stage_route : for s in 1 to MAX_STAGEIDX generate
        constant DISTANCE   : integer := pow2(s);
        constant GROUP_SIZE : integer := 2 * DISTANCE;
        constant NUM_GROUPS : integer := N_POINTS / GROUP_SIZE;
    begin
        gen_lane_route : for lane in 0 to N_DFTMODS-1 generate
            constant JJ    : integer := lane mod DISTANCE;
            constant GG    : integer := lane / DISTANCE;
            constant A_IDX : integer := GG * GROUP_SIZE + JJ;
            constant B_IDX : integer := A_IDX + DISTANCE;
            constant K_IDX : integer := JJ * NUM_GROUPS;
        begin
            a_in_s(s)(lane) <= stage_in((A_IDX+1)*DATA_WIDTH-1 downto A_IDX*DATA_WIDTH);
            b_in_s(s)(lane) <= stage_in((B_IDX+1)*DATA_WIDTH-1 downto B_IDX*DATA_WIDTH);
            k_s(s)(lane)    <= K_IDX;

            out_s(s)((A_IDX+1)*DATA_WIDTH-1 downto A_IDX*DATA_WIDTH) <= lane_sum(lane);
            out_s(s)((B_IDX+1)*DATA_WIDTH-1 downto B_IDX*DATA_WIDTH) <= lane_res(lane);
        end generate gen_lane_route;
    end generate gen_stage_route;

    proc_sel_in : process(stage_index, a_in_s, b_in_s, k_s)
    begin
        sel_a_in <= a_in_s(1);
        sel_b_in <= b_in_s(1);
        sel_k    <= k_s(1);
        for s in 1 to MAX_STAGEIDX loop
            if stage_index = s then
                sel_a_in <= a_in_s(s);
                sel_b_in <= b_in_s(s);
                sel_k    <= k_s(s);
            end if;
        end loop;
    end process;

    gen_lanes : for lane in 0 to N_DFTMODS-1 generate
    begin
        U_DFT : entity work.DFTmod
            generic map (
                DATA_WIDTH => DATA_WIDTH,
                FRAC_WIDTH => FRAC_WIDTH
            )
            port map (
                complex_a_in => sel_a_in(lane),
                complex_b_in => sel_b_in(lane),
                k_in         => sel_k(lane),
                sum_out      => lane_sum(lane),
                res_out      => lane_res(lane)
            );
    end generate gen_lanes;

    proc_sel_out : process(stage_index, out_s)
    begin
        stage_out <= out_s(1);
        for s in 1 to MAX_STAGEIDX loop
            if stage_index = s then
                stage_out <= out_s(s);
            end if;
        end loop;
    end process;

end architecture Behavioral;