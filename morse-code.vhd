LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY morse IS
	PORT (
	Clk50Mhz, reset: IN STD_LOGIC;
	LCD_DATA: OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
	LCD_RW, LCD_EN, LCD_RS: OUT STD_LOGIC;
	LCD_ON, LCD_BLON: OUT STD_LOGIC;
	saida: out std_logic;
	BTN_1, BTN_2, BTN_3: IN STD_LOGIC);
END morse;

ARCHITECTURE teste OF morse IS
TYPE state_type IS (s1,s2,s3,s4,s10,s11,s12,s13,s20,s21,s22,s23,s24);
SIGNAL state: state_type;
CONSTANT max: INTEGER := 50_000;
CONSTANT max2: INTEGER := 50_000_000;
CONSTANT half: INTEGER := max/2;
SIGNAL clockticks: INTEGER RANGE 0 TO max;
SIGNAL clock: STD_LOGIC;
signal clock2: INTEGER RANGE 0 TO max2 := 0;
SUBTYPE ascii IS STD_LOGIC_VECTOR(7 DOWNTO 0);
TYPE charArray IS array(1 to 16) OF ascii;
TYPE initArray IS array(1 to 7) OF ascii;


-- LCD initialization sequence codes
-- 0x38 init four times
-- 0x06 Entry mode set: Increment One; No Shift
-- 0x0F Display control: Display ON; Cursor ON; Blink ON
-- 0x01 Display clear
CONSTANT initcode: initArray := (x"38",x"38",x"38",x"38",x"06",x"0F",x"01");

signal line1: charArray :=
(x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20");
signal line2: charArray :=
(x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20");
SIGNAL count: integer;

type estados is (simb1, inter1, simb2, inter2, simb3, inter3, simb4, inter4, simb5, fim, inter5);
signal ps, ns : estados;

signal mudar : std_logic;
signal codigo, substituir : integer;
signal letra : ascii := x"20";
signal display: std_logic := '0';
signal reset2: std_logic;
signal contador: integer range 0 to 100_000_000;
signal clock2seg: std_logic;
signal posicao: integer range 0 to 40 := 1;
signal escrever, linha: std_logic;
signal troca : integer := 0;

BEGIN
    LCD_ON <= '1';
    LCD_BLON <= '1';
    lcd_control: PROCESS(clock, reset, troca, display)
        BEGIN
            IF(reset = '1' or display = '1') THEN
                count <= 1;
                state <= s1;
            ELSIF(clock'EVENT AND clock = '1') THEN
                CASE state IS
                -- LCD initialization sequence
                   -- The LCD_DATA is written to the LCD at the falling edge of the E line
                   -- therefore we need to toggle the E line for each data write
                    WHEN s1 =>
                        LCD_DATA <= initcode(count);
                        LCD_EN <= '1'; -- EN=1;
                        LCD_RS <= '0'; -- RS=0; an instruction
                        LCD_RW <= '0'; -- R/W'=0; write
                        state <= s2;
                    WHEN s2 =>
                        LCD_EN <= '0'; -- set EN=0;
                        count <= count + 1;
                        IF count + 1 <= 7 THEN
                            state <= s1;
                        ELSE
                            state <= s10;
                        END IF;
                        -- move cursor to first line of display
                    WHEN s10 =>
                        LCD_DATA <= x"80"; -- x80 is address of 1st position on first line
                        LCD_EN <= '1'; -- EN=1;
                        LCD_RS <= '0'; -- RS=0; an instruction
                        LCD_RW <= '0'; -- R/W'=0; write
                        state <= s11;
                    WHEN s11 =>
                        LCD_EN <= '0'; -- EN=0; toggle EN
                        count <= 1;
                        state <= s12;
                    -- write 1st line text
                    WHEN s12 =>
                        LCD_DATA <= line1(count);
                        LCD_EN <= '1'; -- EN=1;
                        LCD_RS <= '1'; -- RS=1; data
                        LCD_RW <= '0'; -- R/W'=0; write
                        state <= s13;
                    WHEN s13 =>
                        LCD_EN <= '0'; -- EN=0; toggle EN
                        count <= count + 1;
                        IF count + 1 <= 16 THEN
                            state <= s12;
                        ELSE
                            state <= s20;
                        END IF;
                        -- move cursor to second line of display
                    WHEN s20 =>
                        LCD_DATA <= x"BF"; --xBF is address of 1st position on second line
                        LCD_EN <= '1'; -- EN=1;
                        LCD_RS <= '0'; -- RS=0; an instruction
                        LCD_RW <= '0'; -- R/W'=0; write
                        state <= s21;
                    WHEN s21 =>
                        LCD_EN <= '0'; -- EN=0; toggle EN
                        count <= 1;
                        state <= s22;
                        -- write 2nd line text
                    WHEN s22 =>
                        LCD_DATA <= line2(count);
                        LCD_EN <= '1'; -- EN=1;
                        LCD_RS <= '1'; -- RS=1; data
                        LCD_RW <= '0'; -- R/W'=0; write
                        state <= s23;
                    WHEN s23 =>
                        LCD_EN <= '0'; -- set EN=0;
                        count <= count + 1;
                        IF count + 1 <= 16 THEN
                            state <= s22;
                        ELSE
                            state <= s24;
                        END IF;
                    WHEN s24 =>
                        state <= s24;
                    WHEN OTHERS =>
                        state <= s24;
                END CASE;
            END IF;
        END PROCESS;

        ClockDivide: PROCESS
            BEGIN
            WAIT UNTIL Clk50Mhz'EVENT and Clk50Mhz = '1';
            IF clockticks < max THEN
                clockticks <= clockticks + 1;
            ELSE
                clockticks <= 0;
            END IF;
            IF clockticks < half THEN
                clock <= '0';
            ELSE
                clock <= '1';
            END IF;
        END PROCESS;

		  ClockDivide2: PROCESS
            BEGIN
				WAIT UNTIL Clk50Mhz'EVENT and Clk50Mhz = '1';

					IF clock2 < max2  THEN
					  clock2 <= clock2 + 1;
					ELSE
						clock2 <= 0;
					END IF;
        END PROCESS ClockDivide2;

		  ---------------------------------------------- CONTADOR

		  clock_proc : process (clock, reset2)
			begin
				  if (reset2 = '1') then
						contador <= 0;
						clock2seg <= '0';
				  elsif rising_edge(clock) then
						if contador = 300 then
							 contador <= 0;
							 clock2seg <= not clock2seg;
						else
							 contador <= contador + 1;  -- Incrementa o contador
						end if;
				  end if;
			 end process clock_proc;

			 contadores : process (clock2seg, reset2)
			 begin
				if (reset2 = '1') then
					troca <= 0;
				elsif rising_edge(clock2seg) then
					troca <= troca + 1;
				end if;
			end process contadores;

		  ----------------------------------------------- CONTADOR FIM



		  morseTradutorSync: PROCESS (clock, reset, ns, ps)
			BEGIN
				if (reset = '1') then
					ps <= simb1;
					codigo <= 0;
				elsif (rising_edge(clock)) then
				   if (mudar = '1') then
						if (BTN_1 = '0') then
							codigo <= codigo * 10 + 1;
						else
							codigo <= codigo * 10 + 5;
						end if;
					end if;

					if (ns = simb1) then
						codigo <= 0;
					end if;

					if (ps = ns) then reset2 <= '0';
					else reset2 <= '1'; end if;

					ps <= ns;
				end if;
			end process morseTradutorSync;

			morseTradutorComb: PROCESS (ps, BTN_1, BTN_2, BTN_3, troca)
			  BEGIN
				case ps is
					when simb1 =>
						if (BTN_1 = '0' or BTN_2 ='0') then
							ns <= inter1;
							mudar <= '1';
						elsif (BTN_3 = '0') then
							ns <= fim;
							mudar <= '0';
						else
							ns <= simb1;
							mudar <= '0';
						end if;
						saida <= '1';
						display <= '0';escrever <= '1';

					when inter1 =>
						if (troca = 2) then
							ns <= simb2;
					    else
							ns <= inter1;
						end if;
						mudar <= '0';
						saida <= '0';display <= '0';escrever <= '0';


					when simb2 =>
						if (BTN_1 = '0' or BTN_2 ='0') then
							ns <= inter2;
							mudar <= '1';
						elsif (BTN_3 = '0') then
							ns <= fim;
							mudar <= '0';
						else
							ns <= simb2;
							mudar <= '0';
						end if;
						saida <= '1';display <= '0';escrever <= '0';


					when inter2 =>
						if (troca = 2) then
							ns <= simb3;
					    else
							ns <= inter2;
						end if;
						mudar <= '0';
						saida <= '0';display <= '0';escrever <= '0';


					when simb3 =>
						if (BTN_1 = '0' or BTN_2 ='0') then
							ns <= inter3;
							mudar <= '1';
						elsif (BTN_3 = '0') then
							ns <= fim;
							mudar <= '0';
						else
							ns <= simb3;
							mudar <= '0';
						end if;
						saida <= '1';display <= '0';escrever <= '0';


					when inter3 =>
						if (troca = 2) then
							ns <= simb4;
					    else
							ns <= inter3;
						end if;
						mudar <= '0';
						saida <= '0';display <= '0';escrever <= '0';


					when simb4 =>
						if (BTN_1 = '0' or BTN_2 ='0') then
							ns <= inter4;
							mudar <= '1';
						elsif (BTN_3 = '0') then
							ns <= fim;
							mudar <= '0';
						else
							ns <= simb4;
							mudar <= '0';
						end if;
						saida <= '1';display <= '0';escrever <= '0';


					when inter4 =>
						if (troca = 2) then
							ns <= simb5;
					    else
							ns <= inter4;
						end if;
						mudar <= '0';
						saida <= '0';display <= '0';escrever <= '0';


					when simb5 =>
						if (BTN_1 = '0' or BTN_2 ='0') then
							ns <= fim;
							mudar <= '1';
						elsif (BTN_3 = '0') then
							ns <= fim;
							mudar <= '0';
						else
							ns <= simb5;
							mudar <= '0';
						end if;
						saida <= '1';display <= '0';escrever <= '0';


					when fim =>
						ns <= inter5;
						mudar <= '0';
						display <= '0';
						escrever <= '0';
						saida <= '0';

					when inter5 =>
						if (troca = 2) then
							ns <= simb1;
					    else
							ns <= inter5;
						end if;
						mudar <= '0';
						display <= '1';
						escrever <= '0';
						saida <= '0';

					when others =>
						ns <= simb1;
						mudar <= '0';
						saida <= '0';display <= '0';escrever <= '0';


				end case;
			end process morseTradutorComb;

			morseTradutorEscr : PROCESS (reset, clock, escrever)
			begin
				if (reset = '1') then
					posicao <= 1;
				elsif (escrever = '1') then
					posicao <= 0;

					lopp : for i in 1 to 16 loop
							  if (line1(i) = x"20") then
									posicao <= i;
									exit lopp;
								end if;
						end loop lopp;

					if (posicao = 0) then
						linha <= '0';
					else
						linha <= '1';
					end if;
				end if;
			end process;

			morseTradutorNums : PROCESS (reset, clock, ps, posicao, letra)
			BEGIN
				if (reset = '1') then
					line1 <= (x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20");
					line2 <= (x"20",x"20",x"20",x"44",x"49",x"47",x"49",x"54",x"45",x"20",x"41",x"43",x"49",x"4D",x"41",x"20");
				elsif (display = '1') then
					substituir <= 0;

					if (linha = '1') then
						line1(posicao) <= letra;
					else
						line1 <= (letra,x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20",x"20");
					end if;
				end if;
			END PROCESS morseTradutorNums;

			-- Traduzindo morse pra ascii
			WITH codigo SELECT
				letra <= x"41" WHEN 15, 		-- A = .-
							x"42" WHEN 5111,		-- B = -...
							x"43" WHEN 5151,		-- C = -.-.
							x"44" WHEN 511,		-- D = -..
							x"45" WHEN 1,			-- E = .
							x"46" WHEN 1151,		-- F = ..-.
							x"47" WHEN 551,		-- G = --.
							x"48" WHEN 1111,		-- H = ....
							x"49" WHEN 11,			-- I = ..
							x"4A" WHEN 1555,		-- J = .---
							x"4B" WHEN 515,		-- K = -.-
							x"4C" WHEN 1511,		-- L = .-..
							x"4D" WHEN 55,			-- M = --
							x"4E" WHEN 51,			-- N = -.
							x"4F" WHEN 555,		-- O = ---
							x"50" WHEN 1551,		-- P = .--.
							x"51" WHEN 5515,		-- Q = --.-
							x"52" WHEN 151,		-- R = .-.
							x"53" WHEN 111,		-- S = ...
							x"54" WHEN 5,			-- T = -
							x"55" WHEN 115,		-- U = ..-
							x"56" WHEN 1115,		-- V = ...-
							x"57" WHEN 155,		-- W = .--
							x"58" WHEN 5115,		-- X = -..-
							x"59" WHEN 5155,		-- Y = -.--
							x"5A" WHEN 5511,		-- Z = --..
							x"30" WHEN 55555,		-- 0 = -----
							x"31" WHEN 15555,		-- 1 = .----
							x"32" WHEN 11555,		-- 2 = ..---
							x"33" WHEN 11155,		-- 3 = ...--
							x"34" WHEN 11115,		-- 4 = ....-
							x"35" WHEN 11111,		-- 5 = .....
							x"36" WHEN 51111,		-- 6 = -....
							x"37" WHEN 55111,		-- 7 = --...
							x"38" WHEN 55511,		-- 8 = ---..
							x"39" WHEN 55551,		-- 9 = ----.
							x"5F" WHEN OTHERS;	-- _
END teste;
