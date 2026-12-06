SET search_path = ahmedyanov_food, exts, public;

CREATE OR REPLACE PROCEDURE ahmedyanov_food.courier_salary()
LANGUAGE plpgsql AS $$
DECLARE
    v_month_start date := date_trunc('month', CURRENT_DATE)::date;
    v_year        int  := EXTRACT(YEAR  FROM v_month_start)::int;
    v_month       int  := EXTRACT(MONTH FROM v_month_start)::int;
    v_cur         record;
    v_coeff       numeric;
    v_new_coeff   numeric;
    v_cnt         bigint;
    v_sum_comm    numeric;
    v_salary      numeric;
BEGIN
    FOR v_cur IN
        SELECT c.courier_id, c.dismissal_date, c.coefficient
        FROM ahmedyanov_food.courier c
        WHERE c.dismissal_date IS NULL OR c.dismissal_date >= v_month_start
    LOOP
        SELECT cp.coefficient_used INTO v_coeff
        FROM ahmedyanov_food.courier_pay cp
        WHERE cp.courier_id = v_cur.courier_id AND cp.year = v_year AND cp.month = v_month;

        IF v_coeff IS NULL THEN
            v_coeff := v_cur.coefficient;
        END IF;

        SELECT COUNT(*), COALESCE(SUM(o.commission), 0)
        INTO v_cnt, v_sum_comm
        FROM ahmedyanov_food.customer_order o
        WHERE o.courier_id = v_cur.courier_id
          AND o.status = 'доставлен'
          AND date_trunc('month', o.order_timestamp)::date = v_month_start;

        v_new_coeff := CASE
            WHEN v_cnt <= 150 THEN 0.1
            WHEN v_cnt <= 250 THEN 0.2
            WHEN v_cnt <= 500 THEN 0.3
            ELSE 0.5
        END;

        v_salary := ROUND(v_coeff * v_sum_comm, 2);

        INSERT INTO ahmedyanov_food.courier_pay (year, month, courier_id, amount, coefficient_used)
        VALUES (v_year, v_month, v_cur.courier_id, v_salary, v_coeff)
        ON CONFLICT (year, month, courier_id)
        DO UPDATE SET amount = EXCLUDED.amount, coefficient_used = EXCLUDED.coefficient_used;

        IF v_cur.dismissal_date IS NULL THEN
            UPDATE ahmedyanov_food.courier
               SET coefficient = v_new_coeff
             WHERE courier_id = v_cur.courier_id;
        END IF;
    END LOOP;
END;
$$;