CREATE OR REPLACE PROCEDURE ahmedyanov_food.add_product(
    p_product_name        ahmedyanov_food.product.product_name%TYPE,
    p_product_category_id uuid,
    p_price               ahmedyanov_food.product.price%TYPE,
    p_restaurant_id       uuid,
    p_photo_url           ahmedyanov_food.product.photo_url%TYPE,
    p_status              ahmedyanov_food.product_status,
    p_description         ahmedyanov_food.product.description%TYPE
)
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ahmedyanov_food.restaurant r
                    WHERE r.restaurant_id = p_restaurant_id) THEN
        RAISE EXCEPTION 'add_product: ресторан с id % не существует', p_restaurant_id
            USING HINT = 'Проверь restaurant_id по таблице restaurant';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ahmedyanov_food.product_category c
                    WHERE c.product_category_id = p_product_category_id) THEN
        RAISE EXCEPTION 'add_product: категория с id % не существует', p_product_category_id
            USING HINT = 'Проверь product_category_id по таблице product_category';
    END IF;

    INSERT INTO ahmedyanov_food.product
        (product_id, product_name, product_category_id, price, restaurant_id,
         photo_url, rating, status, description)
    VALUES
        (exts.uuid_generate_v4(), p_product_name, p_product_category_id, p_price,
         p_restaurant_id, p_photo_url, NULL, p_status, p_description);
EXCEPTION
    WHEN check_violation THEN
        RAISE EXCEPTION 'add_product: значение атрибута нарушает ограничение: %', SQLERRM;
END;
$$;