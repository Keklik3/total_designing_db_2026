CREATE OR REPLACE PROCEDURE ahmedyanov_food.insert_test_data(p_value int)
LANGUAGE plpgsql AS $$
DECLARE
    v_cat_ids      uuid[];
    v_addr_ids     uuid[];
    v_client_ids   uuid[];
    v_cour_ids     uuid[];
    v_rest_ids     uuid[];
    v_order_ids    uuid[];
    v_id           uuid;
    v_i            int;
    v_j            int;
    v_n            int;
    v_idx          int;
    v_client       uuid;
    v_rest         uuid;
    v_cour         uuid;
    v_addr         uuid;
    v_prod         uuid;
    v_price        numeric;
    v_qty          numeric;
    v_sum          numeric;
    v_commission   numeric;
    v_total        numeric;
    v_order_ts     timestamp;
    v_status       ahmedyanov_food.order_status;
    v_cour_status  ahmedyanov_food.courier_status;
    v_hire_date    date;
    v_dismiss_date date;
    v_pos_prods    uuid[];
    v_pos_qty      numeric[];
    v_pos_price    numeric[];
    v_shuffled     uuid[];
    v_used         uuid[];
    v_month        date;
    v_coeff        numeric;
    v_cnt          int;
    v_sum_comm     numeric;
    v_cur          record;
BEGIN
    
    FOR v_i IN 1..p_value LOOP
        INSERT INTO ahmedyanov_food.product_category (product_category_id, product_category_name)
        VALUES (exts.uuid_generate_v4(), 'Категория_' || exts.uuid_generate_v4()::text)
        RETURNING product_category_id INTO v_id;
        v_cat_ids := array_append(v_cat_ids, v_id);
    END LOOP;

    
    FOR v_i IN 1..p_value * 5 LOOP
        INSERT INTO ahmedyanov_food.address (street, house_number, apartment_office)
        VALUES (
            'Улица ' || left(md5(random()::text), 12),
            (1 + floor(random() * 998))::int::text,
            CASE WHEN random() < 0.7
                 THEN 'кв. ' || (1 + floor(random() * 200))::int::text
                 ELSE NULL END
        )
        RETURNING address_id INTO v_id;
        v_addr_ids := array_append(v_addr_ids, v_id);
    END LOOP;

    
    FOR v_i IN 1..p_value LOOP
        v_id := exts.uuid_generate_v4();
        INSERT INTO ahmedyanov_food.client (client_id, login, password, phone_number)
        VALUES (v_id,
                'user_' || v_id::text,
                md5(random()::text),
                '+7-' || left(replace(v_id::text, '-', ''), 10))
        RETURNING client_id INTO v_id;
        v_client_ids := array_append(v_client_ids, v_id);
    END LOOP;

    
    FOREACH v_client IN ARRAY v_client_ids LOOP
        v_n := 1 + floor(random() * 3)::int;
        v_used := '{}';
        v_j := 0;
        WHILE v_j < v_n LOOP
            v_addr := v_addr_ids[p_value + 1 + floor(random() * (p_value * 4))::int];
            IF NOT (v_addr = ANY (v_used)) THEN
                INSERT INTO ahmedyanov_food.client_address (client_id, address_id)
                VALUES (v_client, v_addr);
                v_used := array_append(v_used, v_addr);
                v_j := v_j + 1;
            END IF;
        END LOOP;
    END LOOP;

    
    FOR v_i IN 1..p_value LOOP
        INSERT INTO ahmedyanov_food.restaurant
            (restaurant_id, restaurant_name, address_id, description,
             work_start, work_end, company_details, rating, status)
        VALUES (
            exts.uuid_generate_v4(),
            'Ресторан ' || left(md5(random()::text), 8),
            v_addr_ids[v_i],
            'Описание ресторана ' || v_i::text,
            time '09:00' + (floor(random() * 180)::int || ' minutes')::interval,
            time '18:00' + (floor(random() * 300)::int || ' minutes')::interval,
            'ИНН ' || (1000000000 + floor(random() * 899999999))::bigint::text,
            NULL,
            (enum_range(NULL::ahmedyanov_food.restaurant_status))[1 + floor(random() * 2)::int]
        )
        RETURNING restaurant_id INTO v_id;
        v_rest_ids := array_append(v_rest_ids, v_id);
    END LOOP;

    
    FOR v_i IN 1..p_value LOOP
        v_id := exts.uuid_generate_v4();
        v_hire_date := current_date - (30 + floor(random() * 150))::int;
        IF v_i = 1 THEN
            v_cour_status := 'свободен';
        ELSE
            v_cour_status := (enum_range(NULL::ahmedyanov_food.courier_status))[1 + floor(random() * 4)::int];
        END IF;
        
        IF v_cour_status = 'уволен' THEN
            v_dismiss_date := v_hire_date + 1
                + floor(random() * greatest(1, (current_date - v_hire_date - 1)))::int;
        ELSE
            v_dismiss_date := NULL;
        END IF;
        INSERT INTO ahmedyanov_food.courier
            (courier_id, fio, phone_number, status, hire_date, dismissal_date, coefficient)
        VALUES (
            v_id,
            'Иванов Пётр Сидорович',
            '+7-' || left(replace(v_id::text, '-', ''), 10),
            v_cour_status,
            v_hire_date,
            v_dismiss_date,
            0.1
        );
        v_cour_ids := array_append(v_cour_ids, v_id);
    END LOOP;

    
    FOR v_i IN 1..p_value * 5 LOOP
        v_idx := 1 + ((v_i - 1) % p_value);
        INSERT INTO ahmedyanov_food.product
            (product_id, product_name, product_category_id, restaurant_id,
             price, photo_url, rating, status, description)
        VALUES (
            exts.uuid_generate_v4(),
            'Блюдо ' || left(md5(random()::text), 12),
            v_cat_ids[1 + floor(random() * p_value)::int],
            v_rest_ids[v_idx],
            round((300 + random() * 1200)::numeric, 2),
            CASE WHEN random() < 0.6
                 THEN 'https://cdn.foodexpress.ru/img/' || md5(random()::text) || '.jpg'
                 ELSE NULL END,
            NULL,
            (enum_range(NULL::ahmedyanov_food.product_status))[1 + floor(random() * 3)::int],
            'Описание блюда ' || v_i::text
        );
    END LOOP;

    
    FOR v_i IN 1..p_value * 5 LOOP
        v_client := v_client_ids[1 + floor(random() * p_value)::int];
        v_idx    := 1 + floor(random() * p_value)::int;
        v_rest   := v_rest_ids[v_idx];
        v_cour   := v_cour_ids[1 + floor(random() * p_value)::int];
        SELECT ca.address_id INTO v_addr
          FROM ahmedyanov_food.client_address ca
         WHERE ca.client_id = v_client
         ORDER BY random() LIMIT 1;

        v_status := CASE WHEN random() < 0.6 THEN 'доставлен'::ahmedyanov_food.order_status
                         ELSE (enum_range(NULL::ahmedyanov_food.order_status))[1 + floor(random() * 5)::int]
                    END;
        v_order_ts := localtimestamp - (floor(random() * 178)::int || ' days')::interval
                                   - (floor(random() * 720)::int || ' minutes')::interval;

        
        SELECT array_agg(p.product_id ORDER BY random()) INTO v_shuffled
          FROM ahmedyanov_food.product p
         WHERE p.restaurant_id = v_rest;
        v_n := 1 + floor(random() * least(5, cardinality(v_shuffled)))::int;

        v_pos_prods := '{}'; v_pos_qty := '{}'; v_pos_price := '{}'; v_sum := 0;
        FOR v_j IN 1..v_n LOOP
            v_prod := v_shuffled[v_j];
            SELECT p.price INTO v_price FROM ahmedyanov_food.product p WHERE p.product_id = v_prod;
            v_qty := round((0.5 + random() * 2)::numeric, 1);
            v_pos_prods := array_append(v_pos_prods, v_prod);
            v_pos_qty   := array_append(v_pos_qty, v_qty);
            v_pos_price := array_append(v_pos_price, v_price);
            v_sum := v_sum + round(v_qty * v_price, 2);
        END LOOP;
        
        IF v_sum < 1000 THEN
            v_qty := round(v_pos_qty[1] + (1000.00 - v_sum) / v_pos_price[1] + 0.01, 2);
            v_sum := v_sum - round(v_pos_qty[1] * v_pos_price[1], 2) + round(v_qty * v_pos_price[1], 2);
            v_pos_qty[1] := v_qty;
        END IF;

        v_commission := round(v_sum * 0.1, 2);           -- BR-1.4
        v_total      := v_sum + v_commission;            -- BR-7.10

        INSERT INTO ahmedyanov_food.customer_order
            (order_id, client_id, restaurant_id, courier_id, address_id,
             order_timestamp, delivery_timestamp, order_amount, commission, total_amount,
             status, pay_status, description)
        VALUES (
            exts.uuid_generate_v4(), v_client, v_rest, v_cour, v_addr,
            v_order_ts,
            CASE WHEN v_status = 'доставлен'
                 THEN least(v_order_ts + (60 + floor(random() * 2880)::int || ' minutes')::interval,
                            localtimestamp)
                 ELSE NULL END,
            v_sum, v_commission, v_total,
            v_status, 'оплачен', 'Тестовый заказ ' || v_i::text
        )
        RETURNING order_id INTO v_id;
        v_order_ids := array_append(v_order_ids, v_id);

        FOR v_j IN 1..v_n LOOP
            INSERT INTO ahmedyanov_food.order_structure (order_id, product_id, restaurant_id, quantity)
            VALUES (v_id, v_pos_prods[v_j], v_rest, v_pos_qty[v_j]);
        END LOOP;
    END LOOP;

    
    FOREACH v_id IN ARRAY v_order_ids LOOP
        INSERT INTO ahmedyanov_food.payment
            (payment_id, order_id, payment_type, amount, transaction_id, transaction_timestamp, status)
        SELECT exts.uuid_generate_v4(), v_id,
               (enum_range(NULL::ahmedyanov_food.payment_type))[1 + floor(random() * 3)::int],
               o.total_amount,
               exts.uuid_generate_v4()::text,
               least(o.order_timestamp + (1 + floor(random() * 60)::int || ' minutes')::interval,
                     localtimestamp),
               'успех'
          FROM ahmedyanov_food.customer_order o
         WHERE o.order_id = v_id;
    END LOOP;

    
    FOREACH v_id IN ARRAY v_order_ids LOOP
        v_n := 1 + floor(random() * 3)::int;   -- 1 блюдо, 2 ресторан, 3 заказ
        IF v_n = 1 THEN
            SELECT os.product_id INTO v_prod
              FROM ahmedyanov_food.order_structure os
             WHERE os.order_id = v_id
             ORDER BY random() LIMIT 1;
            IF v_prod IS NULL THEN v_n := 2; END IF;
        END IF;
        INSERT INTO ahmedyanov_food.review
            (review_id, client_id, order_id, review_timestamp, entity_id, entity_type,
             description, photo_url, rating)
        SELECT exts.uuid_generate_v4(), o.client_id, o.order_id,
               least(o.order_timestamp + (120 + floor(random() * 4320)::int || ' minutes')::interval,
                     localtimestamp),
               CASE v_n WHEN 1 THEN v_prod WHEN 2 THEN o.restaurant_id ELSE o.order_id END,
               CASE v_n WHEN 1 THEN 'блюдо'::ahmedyanov_food.review_entity_type
                        WHEN 2 THEN 'ресторан'::ahmedyanov_food.review_entity_type
                        ELSE 'заказ'::ahmedyanov_food.review_entity_type END,
               'Тестовый отзыв ' || v_n::text,
               CASE WHEN random() < 0.5
                    THEN 'https://cdn.foodexpress.ru/rev/' || md5(random()::text) || '.jpg'
                    ELSE NULL END,
               (1 + floor(random() * 5))::numeric
          FROM ahmedyanov_food.customer_order o
         WHERE o.order_id = v_id;
    END LOOP;

    
    UPDATE ahmedyanov_food.product p
       SET rating = r.avg_rating
      FROM (SELECT entity_id, round(avg(rating), 2) AS avg_rating
              FROM ahmedyanov_food.review
             WHERE entity_type = 'блюдо'
             GROUP BY entity_id) r
     WHERE p.product_id = r.entity_id;
    UPDATE ahmedyanov_food.product p
       SET rating = NULL
     WHERE NOT EXISTS (SELECT 1 FROM ahmedyanov_food.review rv
                        WHERE rv.entity_type = 'блюдо' AND rv.entity_id = p.product_id);
    UPDATE ahmedyanov_food.restaurant rt
       SET rating = r.avg_rating
      FROM (SELECT entity_id, round(avg(rating), 2) AS avg_rating
              FROM ahmedyanov_food.review
             WHERE entity_type = 'ресторан'
             GROUP BY entity_id) r
     WHERE rt.restaurant_id = r.entity_id;
    UPDATE ahmedyanov_food.restaurant rt
       SET rating = NULL
     WHERE NOT EXISTS (SELECT 1 FROM ahmedyanov_food.review rv
                        WHERE rv.entity_type = 'ресторан' AND rv.entity_id = rt.restaurant_id);

    
    FOR v_cur IN SELECT c.courier_id, c.dismissal_date
                   FROM ahmedyanov_food.courier c
                  WHERE c.courier_id = ANY (v_cour_ids) LOOP
        v_coeff := 0.1;
        FOR v_month IN SELECT generate_series(
                           date_trunc('month', current_date - interval '5 months'),
                           date_trunc('month', current_date),
                           interval '1 month')::date LOOP
            SELECT count(*), coalesce(sum(o.commission), 0)
              INTO v_cnt, v_sum_comm
              FROM ahmedyanov_food.customer_order o
             WHERE o.courier_id = v_cur.courier_id
               AND o.status = 'доставлен'
               AND date_trunc('month', o.order_timestamp) = v_month;
            INSERT INTO ahmedyanov_food.courier_pay (year, month, courier_id, amount, coefficient_used)
            VALUES (extract(year FROM v_month)::int,
                    extract(month FROM v_month)::int,
                    v_cur.courier_id,
                    round(v_coeff * v_sum_comm, 2),
                    v_coeff);
            IF v_cur.dismissal_date IS NULL
               OR v_cur.dismissal_date > (v_month + interval '1 month - 1 day')::date THEN
                v_coeff := CASE WHEN v_cnt <= 150 THEN 0.1
                                WHEN v_cnt <= 250 THEN 0.2
                                WHEN v_cnt <= 500 THEN 0.3
                                ELSE 0.5 END;
            END IF;
        END LOOP;
        UPDATE ahmedyanov_food.courier SET coefficient = v_coeff WHERE courier_id = v_cur.courier_id;
    END LOOP;
END;
$$;


CREATE OR REPLACE PROCEDURE ahmedyanov_food.erase_test_data()
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM ahmedyanov_food.review;
    DELETE FROM ahmedyanov_food.payment;
    DELETE FROM ahmedyanov_food.order_structure;
    DELETE FROM ahmedyanov_food.customer_order;
    DELETE FROM ahmedyanov_food.courier_pay;
    DELETE FROM ahmedyanov_food.product;
    DELETE FROM ahmedyanov_food.client_address;
    DELETE FROM ahmedyanov_food.restaurant;
    DELETE FROM ahmedyanov_food.courier;
    DELETE FROM ahmedyanov_food.product_category;
    DELETE FROM ahmedyanov_food.client;
    DELETE FROM ahmedyanov_food.address;
END;
$$;