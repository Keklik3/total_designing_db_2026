CREATE OR REPLACE FUNCTION ahmedyanov_food.rating_change() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    
    IF TG_OP <> 'INSERT' THEN
        IF OLD.entity_type = 'блюдо' THEN
            UPDATE ahmedyanov_food.product p
               SET rating = (SELECT round(avg(rv.rating), 2)
                               FROM ahmedyanov_food.review rv
                              WHERE rv.entity_type = 'блюдо'
                                AND rv.entity_id = OLD.entity_id)
             WHERE p.product_id = OLD.entity_id;
        ELSIF OLD.entity_type = 'ресторан' THEN
            UPDATE ahmedyanov_food.restaurant r
               SET rating = (SELECT round(avg(rv.rating), 2)
                               FROM ahmedyanov_food.review rv
                              WHERE rv.entity_type = 'ресторан'
                                AND rv.entity_id = OLD.entity_id)
             WHERE r.restaurant_id = OLD.entity_id;
        END IF;
    END IF;


    IF TG_OP <> 'DELETE' THEN
        IF NEW.entity_type = 'блюдо' THEN
            UPDATE ahmedyanov_food.product p
               SET rating = (SELECT round(avg(rv.rating), 2)
                               FROM ahmedyanov_food.review rv
                              WHERE rv.entity_type = 'блюдо'
                                AND rv.entity_id = NEW.entity_id)
             WHERE p.product_id = NEW.entity_id;
        ELSIF NEW.entity_type = 'ресторан' THEN
            UPDATE ahmedyanov_food.restaurant r
               SET rating = (SELECT round(avg(rv.rating), 2)
                               FROM ahmedyanov_food.review rv
                              WHERE rv.entity_type = 'ресторан'
                                AND rv.entity_id = NEW.entity_id)
             WHERE r.restaurant_id = NEW.entity_id;
        END IF;
        RETURN NEW;
    END IF;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS review_rating_change ON ahmedyanov_food.review;
CREATE TRIGGER review_rating_change
    AFTER INSERT OR UPDATE OR DELETE ON ahmedyanov_food.review
    FOR EACH ROW EXECUTE FUNCTION ahmedyanov_food.rating_change();


CREATE OR REPLACE FUNCTION ahmedyanov_food.review_entity_check() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_ok boolean := false;
BEGIN
    IF NEW.entity_type = 'блюдо' THEN
        v_ok := EXISTS (SELECT 1 FROM ahmedyanov_food.order_structure os
                         WHERE os.order_id = NEW.order_id AND os.product_id = NEW.entity_id);
    ELSIF NEW.entity_type = 'ресторан' THEN
        v_ok := EXISTS (SELECT 1 FROM ahmedyanov_food.customer_order o
                         WHERE o.order_id = NEW.order_id AND o.restaurant_id = NEW.entity_id);
    ELSIF NEW.entity_type = 'заказ' THEN
        v_ok := (NEW.entity_id = NEW.order_id);
    END IF;
    IF NOT v_ok THEN
        RAISE EXCEPTION 'review: объект % типа % не входит в заказ % — отзыв запрещён (BR-9.2)',
            NEW.entity_id, NEW.entity_type, NEW.order_id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS review_entity_check ON ahmedyanov_food.review;
CREATE TRIGGER review_entity_check
    BEFORE INSERT OR UPDATE ON ahmedyanov_food.review
    FOR EACH ROW EXECUTE FUNCTION ahmedyanov_food.review_entity_check();