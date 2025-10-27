DROP PROCEDURE IF EXISTS PlaceOrder;
DELIMITER $$

CREATE PROCEDURE PlaceOrder(
    IN cust_id INT,
    IN food_id_list TEXT,
    IN qty_list TEXT
)
BEGIN
    DECLARE new_order_id INT;
    DECLARE i INT DEFAULT 1;
    DECLARE num_items INT;
    DECLARE fid INT;
    DECLARE q INT;
    DECLARE price_of_item DECIMAL(10,2);
    DECLARE computed_total DECIMAL(12,2);
    DECLARE err_msg VARCHAR(255);

    -- Basic validation: ensure customer exists
    IF (SELECT COUNT(*) FROM Customer WHERE customer_id = cust_id) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Customer does not exist.';
    END IF;

    INSERT INTO Orders (customer_id, status, total_amount) VALUES (cust_id, 'Pending', 0.00);
    SET new_order_id = LAST_INSERT_ID();

    SET num_items = CASE
        WHEN TRIM(food_id_list) = '' THEN 0
        ELSE (LENGTH(food_id_list) - LENGTH(REPLACE(food_id_list, ',', '')) + 1)
    END;

    WHILE i <= num_items DO
        SET fid = CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(food_id_list, ',', i), ',', -1) AS UNSIGNED);
        SET q = CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(qty_list, ',', i), ',', -1) AS UNSIGNED);

        -- Validate food item
        IF (SELECT COUNT(*) FROM FoodItem WHERE food_id = fid) = 0 THEN
            SET err_msg = CONCAT('Invalid food_id: ', fid);
            DELETE FROM Orders WHERE order_id = new_order_id;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = err_msg;
        END IF;

        -- Validate quantity
        IF q <= 0 THEN
            SET err_msg = 'Quantity must be >= 1 for each item.';
            DELETE FROM Orders WHERE order_id = new_order_id;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = err_msg;
        END IF;

        SELECT price INTO price_of_item FROM FoodItem WHERE food_id = fid;
        SET computed_total = ROUND(price_of_item * q, 2);

        INSERT INTO OrderDetails (order_id, food_id, quantity, total_price)
        VALUES (new_order_id, fid, q, computed_total);

        SET i = i + 1;
    END WHILE;

    -- Triggers automatically update Orders.total_amount
END$$

DELIMITER ;
