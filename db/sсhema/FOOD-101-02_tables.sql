DROP TABLE IF EXISTS
    ahmedyanov_food.review,
    ahmedyanov_food.order_structure,
    ahmedyanov_food.payment,
    ahmedyanov_food.customer_order,
    ahmedyanov_food.product,
    ahmedyanov_food.product_category,
    ahmedyanov_food.courier_pay,
    ahmedyanov_food.courier,
    ahmedyanov_food.restaurant,
    ahmedyanov_food.client_address,
    ahmedyanov_food.address,
    ahmedyanov_food.client
CASCADE;

CREATE TABLE ahmedyanov_food.client (
    client_id    uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    login        varchar(50) NOT NULL,
    password     varchar(32) NOT NULL,
    phone_number varchar(20) NOT NULL,
    CONSTRAINT client_login_key    UNIQUE (login),
    CONSTRAINT client_phone_key    UNIQUE (phone_number),
    CONSTRAINT client_password_chk CHECK (password ~ '^[0-9a-f]{32}$')
);

CREATE TABLE ahmedyanov_food.address (
    address_id       uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    street           varchar(100) NOT NULL,
    house_number     varchar(10)  NOT NULL,
    apartment_office varchar(10)
);

CREATE TABLE ahmedyanov_food.client_address (
    client_id  uuid NOT NULL REFERENCES ahmedyanov_food.client(client_id),
    address_id uuid NOT NULL REFERENCES ahmedyanov_food.address(address_id),
    PRIMARY KEY (client_id, address_id)
);

CREATE TABLE ahmedyanov_food.restaurant (
    restaurant_id   uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    restaurant_name varchar(100) NOT NULL,
    address_id      uuid NOT NULL,
    description     text NOT NULL,
    work_start      time NOT NULL,
    work_end        time NOT NULL,
    company_details text NOT NULL,
    rating          numeric(3,2),
    status          ahmedyanov_food.restaurant_status NOT NULL DEFAULT 'активен',
    CONSTRAINT restaurant_address_key  UNIQUE (address_id),
    CONSTRAINT restaurant_address_fkey FOREIGN KEY (address_id)
        REFERENCES ahmedyanov_food.address(address_id),
    CONSTRAINT restaurant_rating_chk   CHECK (rating >= 0 AND rating <= 5),
    CONSTRAINT restaurant_hours_chk    CHECK (work_end > work_start)
);

CREATE TABLE ahmedyanov_food.courier (
    courier_id     uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    fio            varchar(100) NOT NULL,
    phone_number   varchar(20)  NOT NULL,
    status         ahmedyanov_food.courier_status NOT NULL DEFAULT 'свободен',
    hire_date      date NOT NULL,
    dismissal_date date,
    coefficient    numeric(2,1) NOT NULL DEFAULT 0.1,
    CONSTRAINT courier_coeff_chk     CHECK (coefficient >= 0.1 AND coefficient <= 0.5),
    CONSTRAINT courier_dismissal_chk CHECK (status <> 'уволен' OR dismissal_date IS NOT NULL),
    CONSTRAINT courier_dates_chk     CHECK (dismissal_date IS NULL OR dismissal_date >= hire_date)
);

CREATE TABLE ahmedyanov_food.courier_pay (
    year             int  NOT NULL,
    month            int  NOT NULL,
    courier_id       uuid NOT NULL REFERENCES ahmedyanov_food.courier(courier_id),
    amount           numeric(12,2) NOT NULL,
    coefficient_used numeric(2,1)  NOT NULL,
    PRIMARY KEY (year, month, courier_id),
    CONSTRAINT courier_pay_month_chk  CHECK (month BETWEEN 1 AND 12),
    CONSTRAINT courier_pay_amount_chk CHECK (amount >= 0),
    CONSTRAINT courier_pay_coeff_chk  CHECK (coefficient_used >= 0.1 AND coefficient_used <= 0.5)
);

CREATE TABLE ahmedyanov_food.product_category (
    product_category_id   uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    product_category_name varchar(50) NOT NULL,
    CONSTRAINT product_category_name_key UNIQUE (product_category_name)
);

CREATE TABLE ahmedyanov_food.product (
    product_id          uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    product_name        varchar(100) NOT NULL,
    product_category_id uuid NOT NULL REFERENCES ahmedyanov_food.product_category(product_category_id),
    restaurant_id       uuid NOT NULL REFERENCES ahmedyanov_food.restaurant(restaurant_id),
    price               numeric(10,2) NOT NULL,
    photo_url           text,
    rating              numeric(3,2),
    status              ahmedyanov_food.product_status NOT NULL DEFAULT 'доступно',
    description         text NOT NULL,
    CONSTRAINT product_price_chk  CHECK (price >= 0),
    CONSTRAINT product_rating_chk CHECK (rating >= 0 AND rating <= 5)
);

CREATE TABLE ahmedyanov_food.customer_order (
    order_id           uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    client_id          uuid NOT NULL REFERENCES ahmedyanov_food.client(client_id),
    restaurant_id      uuid NOT NULL REFERENCES ahmedyanov_food.restaurant(restaurant_id),
    courier_id         uuid NOT NULL REFERENCES ahmedyanov_food.courier(courier_id),
    address_id         uuid NOT NULL REFERENCES ahmedyanov_food.address(address_id),
    order_timestamp    timestamp NOT NULL DEFAULT now(),
    delivery_timestamp timestamp,
    order_amount       numeric(12,2) NOT NULL,
    commission         numeric(12,2) NOT NULL,
    total_amount       numeric(12,2) NOT NULL,
    status             ahmedyanov_food.order_status     NOT NULL DEFAULT 'создан',
    pay_status         ahmedyanov_food.order_pay_status NOT NULL DEFAULT 'ожидает',
    description        text NOT NULL,
    CONSTRAINT order_total_min_chk   CHECK (total_amount >= 1000),
    CONSTRAINT order_amounts_chk     CHECK (order_amount >= 0 AND commission >= 0),
    CONSTRAINT order_commission_chk  CHECK (commission = ROUND(order_amount * 0.1, 2)),
    CONSTRAINT order_total_chk       CHECK (total_amount = order_amount + commission),
    CONSTRAINT order_delivery_ts_chk CHECK (delivery_timestamp IS NULL OR delivery_timestamp >= order_timestamp),
    CONSTRAINT order_delivered_chk   CHECK (status <> 'доставлен' OR delivery_timestamp IS NOT NULL)
);

CREATE TABLE ahmedyanov_food.payment (
    payment_id            uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    order_id              uuid NOT NULL REFERENCES ahmedyanov_food.customer_order(order_id),
    payment_type          ahmedyanov_food.payment_type   NOT NULL,
    amount                numeric(12,2) NOT NULL,
    transaction_id        varchar(64)   NOT NULL,
    transaction_timestamp timestamp     NOT NULL,
    status                ahmedyanov_food.payment_status NOT NULL DEFAULT 'в_обработке',
    CONSTRAINT payment_transaction_key UNIQUE (transaction_id),
    CONSTRAINT payment_amount_chk      CHECK (amount > 0)
);

CREATE TABLE ahmedyanov_food.order_structure (
    order_id   uuid NOT NULL REFERENCES ahmedyanov_food.customer_order(order_id),
    product_id uuid NOT NULL REFERENCES ahmedyanov_food.product(product_id),
    quantity   numeric(6,2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    CONSTRAINT order_structure_qty_chk CHECK (quantity > 0)
);

CREATE TABLE ahmedyanov_food.review (
    review_id        uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),
    client_id        uuid NOT NULL REFERENCES ahmedyanov_food.client(client_id),
    order_id         uuid NOT NULL REFERENCES ahmedyanov_food.customer_order(order_id),
    review_timestamp timestamp NOT NULL DEFAULT now(),
    entity_id        uuid NOT NULL,
    entity_type      ahmedyanov_food.review_entity_type NOT NULL,
    description      text NOT NULL,
    photo_url        text,
    rating           numeric(2,1) NOT NULL,
    CONSTRAINT review_rating_chk CHECK (rating >= 1 AND rating <= 5),
    CONSTRAINT review_entity_key UNIQUE (order_id, entity_type, entity_id)
);

SELECT count(*) AS tbl_count
FROM information_schema.tables
WHERE table_schema = 'ahmedyanov_food'
  AND table_type = 'BASE TABLE';