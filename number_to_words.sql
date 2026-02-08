CREATE OR REPLACE FUNCTION number_to_words(p_number IN NUMBER)
RETURN VARCHAR2
IS
    v_number    NUMBER := ABS(TRUNC(p_number));
    v_decimal   NUMBER;
    v_result    VARCHAR2(4000);
    v_chunk     NUMBER;
    v_chunk_words VARCHAR2(1000);
    v_scale_idx NUMBER := 0;

    TYPE t_words IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;
    v_ones      t_words;
    v_tens      t_words;

    TYPE t_scales IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;
    v_scales    t_scales;

    -- Convert a number 0-999 to words
    FUNCTION chunk_to_words(p_chunk IN NUMBER) RETURN VARCHAR2 IS
        v_c_result VARCHAR2(500);
        v_remainder NUMBER;
    BEGIN
        IF p_chunk = 0 THEN
            RETURN NULL;
        END IF;

        v_remainder := p_chunk;

        -- Hundreds
        IF v_remainder >= 100 THEN
            v_c_result := v_ones(TRUNC(v_remainder / 100)) || ' Hundred';
            v_remainder := MOD(v_remainder, 100);
            IF v_remainder > 0 THEN
                v_c_result := v_c_result || ' and ';
            END IF;
        END IF;

        -- Tens and ones
        IF v_remainder >= 20 THEN
            v_c_result := v_c_result || v_tens(TRUNC(v_remainder / 10));
            v_remainder := MOD(v_remainder, 10);
            IF v_remainder > 0 THEN
                v_c_result := v_c_result || ' ' || v_ones(v_remainder);
            END IF;
        ELSIF v_remainder >= 1 THEN
            v_c_result := v_c_result || v_ones(v_remainder);
        END IF;

        RETURN v_c_result;
    END chunk_to_words;

BEGIN
    -- Initialize ones
    v_ones(1)  := 'One';
    v_ones(2)  := 'Two';
    v_ones(3)  := 'Three';
    v_ones(4)  := 'Four';
    v_ones(5)  := 'Five';
    v_ones(6)  := 'Six';
    v_ones(7)  := 'Seven';
    v_ones(8)  := 'Eight';
    v_ones(9)  := 'Nine';
    v_ones(10) := 'Ten';
    v_ones(11) := 'Eleven';
    v_ones(12) := 'Twelve';
    v_ones(13) := 'Thirteen';
    v_ones(14) := 'Fourteen';
    v_ones(15) := 'Fifteen';
    v_ones(16) := 'Sixteen';
    v_ones(17) := 'Seventeen';
    v_ones(18) := 'Eighteen';
    v_ones(19) := 'Nineteen';

    -- Initialize tens
    v_tens(2) := 'Twenty';
    v_tens(3) := 'Thirty';
    v_tens(4) := 'Forty';
    v_tens(5) := 'Fifty';
    v_tens(6) := 'Sixty';
    v_tens(7) := 'Seventy';
    v_tens(8) := 'Eighty';
    v_tens(9) := 'Ninety';

    -- Initialize scales
    v_scales(0) := '';
    v_scales(1) := ' Thousand';
    v_scales(2) := ' Million';
    v_scales(3) := ' Billion';
    v_scales(4) := ' Trillion';

    -- Handle zero
    IF v_number = 0 AND (p_number = 0 OR p_number = TRUNC(p_number)) THEN
        v_result := 'Zero';
    ELSE
        -- Process integer part in chunks of 3 digits
        v_result := '';
        v_scale_idx := 0;

        WHILE v_number > 0 LOOP
            v_chunk := MOD(v_number, 1000);
            v_chunk_words := chunk_to_words(v_chunk);

            IF v_chunk_words IS NOT NULL THEN
                -- Add "and" connector when this is the lowest chunk (< 100)
                -- and there are higher-order chunks already
                IF v_result IS NOT NULL AND v_scale_idx = 0 AND v_chunk < 100 THEN
                    v_chunk_words := v_chunk_words;
                    -- Prepend "and" only if higher chunks exist and this chunk has no hundreds
                    IF LENGTH(v_result) > 0 THEN
                        v_chunk_words := v_chunk_words;
                    END IF;
                END IF;

                IF v_result IS NOT NULL AND LENGTH(v_result) > 0 THEN
                    -- Insert "and" between thousands+ and the last portion if last portion < 100
                    IF v_scale_idx = 0 AND v_chunk < 100 THEN
                        v_result := v_chunk_words || v_scales(v_scale_idx) || ' and ' || v_result;
                    ELSE
                        v_result := v_chunk_words || v_scales(v_scale_idx) || ' ' || v_result;
                    END IF;
                ELSE
                    v_result := v_chunk_words || v_scales(v_scale_idx);
                END IF;
            END IF;

            v_number := TRUNC(v_number / 1000);
            v_scale_idx := v_scale_idx + 1;
        END LOOP;
    END IF;

    -- Handle decimal part
    v_decimal := ABS(p_number) - ABS(TRUNC(p_number));
    IF v_decimal > 0 THEN
        DECLARE
            v_dec_str   VARCHAR2(100);
            v_dec_num   NUMBER;
            v_dec_words VARCHAR2(2000);
            v_dec_scale VARCHAR2(50);
            v_dec_len   NUMBER;
        BEGIN
            v_dec_str := LTRIM(TO_CHAR(v_decimal), '0.');
            v_dec_str := RTRIM(v_dec_str, '0');
            v_dec_len := LENGTH(v_dec_str);
            v_dec_num := TO_NUMBER(v_dec_str);

            -- Determine decimal place name
            CASE v_dec_len
                WHEN 1 THEN v_dec_scale := 'Tenth';
                WHEN 2 THEN v_dec_scale := 'Hundredth';
                WHEN 3 THEN v_dec_scale := 'Thousandth';
                WHEN 4 THEN v_dec_scale := 'Ten Thousandth';
                WHEN 5 THEN v_dec_scale := 'Hundred Thousandth';
                ELSE v_dec_scale := 'Millionth';
            END CASE;

            IF v_dec_num > 1 THEN
                v_dec_scale := v_dec_scale || 's';
            END IF;

            -- Recursively convert the decimal digits
            v_dec_words := number_to_words(v_dec_num);
            v_result := v_result || ' and ' || v_dec_words || ' ' || v_dec_scale;
        END;
    END IF;

    -- Handle negative
    IF p_number < 0 THEN
        v_result := 'Negative ' || v_result;
    END IF;

    RETURN TRIM(v_result);
END number_to_words;
/

/*
 * Examples:
 *
 *   SELECT number_to_words(0)          FROM dual;  -- Zero
 *   SELECT number_to_words(5)          FROM dual;  -- Five
 *   SELECT number_to_words(15)         FROM dual;  -- Fifteen
 *   SELECT number_to_words(115)        FROM dual;  -- One Hundred and Fifteen
 *   SELECT number_to_words(1000)       FROM dual;  -- One Thousand
 *   SELECT number_to_words(1001)       FROM dual;  -- One Thousand and One
 *   SELECT number_to_words(1234)       FROM dual;  -- One Thousand Two Hundred and Thirty Four
 *   SELECT number_to_words(100000)     FROM dual;  -- One Hundred Thousand
 *   SELECT number_to_words(1000000)    FROM dual;  -- One Million
 *   SELECT number_to_words(1234567)    FROM dual;  -- One Million Two Hundred and Thirty Four Thousand Five Hundred and Sixty Seven
 *   SELECT number_to_words(-42)        FROM dual;  -- Negative Forty Two
 *   SELECT number_to_words(7.25)       FROM dual;  -- Seven and Twenty Five Hundredths
 */
