CREATE SCHEMA IF NOT EXISTS ahmedyanov_food;

CREATE TYPE ahmedyanov_food.restaurant_status  AS ENUM ('активен','неактивен');
CREATE TYPE ahmedyanov_food.product_status     AS ENUM ('доступно','нет_в_наличии','архив');
CREATE TYPE ahmedyanov_food.courier_status     AS ENUM ('свободен','занят','на_доставке','уволен');
CREATE TYPE ahmedyanov_food.order_status       AS ENUM ('создан','готовится','в_доставке','доставлен','отменён');
CREATE TYPE ahmedyanov_food.order_pay_status   AS ENUM ('ожидает','оплачен','ошибка');
CREATE TYPE ahmedyanov_food.payment_status     AS ENUM ('успех','ошибка','в_обработке');
CREATE TYPE ahmedyanov_food.payment_type       AS ENUM ('карта','наличные','безнал');
CREATE TYPE ahmedyanov_food.review_entity_type AS ENUM ('блюдо','ресторан','заказ');