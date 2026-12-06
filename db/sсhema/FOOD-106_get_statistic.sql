CREATE OR REPLACE FUNCTION ahmedyanov_food.get_statistic()
RETURNS TABLE (
    restaurant_name   varchar,
    best_product_name varchar,
    total_amount      numeric,
    avg_amount        numeric,
    best_user         varchar
)
LANGUAGE sql
STABLE
AS $$
    WITH stats AS (
        
        SELECT restaurant_id,
               SUM(total_amount) AS total_amount,
               AVG(total_amount) AS avg_amount
        FROM ahmedyanov_food.customer_order
        WHERE status = 'доставлен'
        GROUP BY restaurant_id
    ),
    top_products AS (
        
        SELECT DISTINCT ON (co.restaurant_id)
               co.restaurant_id,
               p.product_name
        FROM ahmedyanov_food.customer_order co
        JOIN ahmedyanov_food.order_structure os ON os.order_id = co.order_id
        JOIN ahmedyanov_food.product p ON p.product_id = os.product_id
        WHERE co.status = 'доставлен'
        GROUP BY co.restaurant_id, p.product_id, p.product_name
        ORDER BY co.restaurant_id, SUM(os.quantity) DESC, RANDOM()
    ),
    top_users AS (
        
        SELECT DISTINCT ON (co.restaurant_id)
               co.restaurant_id,
               c.login
        FROM ahmedyanov_food.customer_order co
        JOIN ahmedyanov_food.client c ON c.client_id = co.client_id
        WHERE co.status = 'доставлен'
        GROUP BY co.restaurant_id, c.client_id, c.login
        ORDER BY co.restaurant_id, COUNT(*) DESC, RANDOM()
    )
  
    SELECT r.restaurant_name,
           tp.product_name,
           COALESCE(s.total_amount, 0),
           s.avg_amount,
           tu.login
    FROM ahmedyanov_food.restaurant r
    LEFT JOIN stats s ON s.restaurant_id = r.restaurant_id
    LEFT JOIN top_products tp ON tp.restaurant_id = r.restaurant_id
    LEFT JOIN top_users tu ON tu.restaurant_id = r.restaurant_id
    ORDER BY r.restaurant_name;
$$;