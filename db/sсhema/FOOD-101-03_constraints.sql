ALTER TABLE ahmedyanov_food.customer_order
    DROP CONSTRAINT IF EXISTS order_client_address_fkey;
ALTER TABLE ahmedyanov_food.customer_order
    ADD CONSTRAINT order_client_address_fkey
    FOREIGN KEY (client_id, address_id)
    REFERENCES ahmedyanov_food.client_address (client_id, address_id);

ALTER TABLE ahmedyanov_food.product
    DROP CONSTRAINT IF EXISTS product_id_restaurant_key;
ALTER TABLE ahmedyanov_food.product
    ADD CONSTRAINT product_id_restaurant_key UNIQUE (product_id, restaurant_id);

ALTER TABLE ahmedyanov_food.customer_order
    DROP CONSTRAINT IF EXISTS order_id_restaurant_key;
ALTER TABLE ahmedyanov_food.customer_order
    ADD CONSTRAINT order_id_restaurant_key UNIQUE (order_id, restaurant_id);

ALTER TABLE ahmedyanov_food.order_structure
    ADD COLUMN IF NOT EXISTS restaurant_id uuid NOT NULL;

ALTER TABLE ahmedyanov_food.order_structure
    DROP CONSTRAINT IF EXISTS order_structure_product_restaurant_fkey;
ALTER TABLE ahmedyanov_food.order_structure
    ADD CONSTRAINT order_structure_product_restaurant_fkey
    FOREIGN KEY (product_id, restaurant_id)
    REFERENCES ahmedyanov_food.product (product_id, restaurant_id);

ALTER TABLE ahmedyanov_food.order_structure
    DROP CONSTRAINT IF EXISTS order_structure_order_restaurant_fkey;
ALTER TABLE ahmedyanov_food.order_structure
    ADD CONSTRAINT order_structure_order_restaurant_fkey
    FOREIGN KEY (order_id, restaurant_id)
    REFERENCES ahmedyanov_food.customer_order (order_id, restaurant_id);

ALTER TABLE ahmedyanov_food.customer_order
    DROP CONSTRAINT IF EXISTS order_id_total_key;
ALTER TABLE ahmedyanov_food.customer_order
    ADD CONSTRAINT order_id_total_key UNIQUE (order_id, total_amount);

ALTER TABLE ahmedyanov_food.payment
    DROP CONSTRAINT IF EXISTS payment_amount_matches_order_fkey;
ALTER TABLE ahmedyanov_food.payment
    ADD CONSTRAINT payment_amount_matches_order_fkey
    FOREIGN KEY (order_id, amount)
    REFERENCES ahmedyanov_food.customer_order (order_id, total_amount);

CREATE UNIQUE INDEX IF NOT EXISTS payment_one_success_idx
    ON ahmedyanov_food.payment (order_id)
    WHERE status = 'успех';

ALTER TABLE ahmedyanov_food.restaurant
    DROP CONSTRAINT IF EXISTS restaurant_address_fkey;
ALTER TABLE ahmedyanov_food.restaurant
    ADD CONSTRAINT restaurant_address_fkey
    FOREIGN KEY (address_id) REFERENCES ahmedyanov_food.address (address_id)
    ON DELETE RESTRICT;

ALTER TABLE ahmedyanov_food.client_address
    DROP CONSTRAINT IF EXISTS client_address_address_id_fkey;
ALTER TABLE ahmedyanov_food.client_address
    ADD CONSTRAINT client_address_address_id_fkey
    FOREIGN KEY (address_id) REFERENCES ahmedyanov_food.address (address_id)
    ON DELETE RESTRICT;