-- ============================================================
-- SRABS Database Setup Script
-- Paste into pgAdmin4 Query Tool and hit F5 / Execute
-- ============================================================

-- ─── TABLES ──────────────────────────────────────────────────

CREATE TABLE categories (
    id        SERIAL PRIMARY KEY,
    name      VARCHAR(100) NOT NULL UNIQUE,
    parent_id INTEGER REFERENCES categories(id)
);

CREATE TABLE products (
    id              SERIAL PRIMARY KEY,
    category_id     INTEGER REFERENCES categories(id),
    name            VARCHAR(255) NOT NULL,
    brand           VARCHAR(100),
    price           NUMERIC(10,2) NOT NULL,
    unit_quantity   NUMERIC(10,2),
    unit_type       VARCHAR(20),
    nutrition_score INTEGER CHECK (nutrition_score BETWEEN -15 AND 100),
    is_available    BOOLEAN DEFAULT TRUE,
    image_url       TEXT
);

CREATE TABLE users (
    id       SERIAL PRIMARY KEY,
    username VARCHAR(50)  NOT NULL UNIQUE,
    email    VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL
);

CREATE TABLE shopping_lists (
    id         SERIAL PRIMARY KEY,
    user_id    INTEGER REFERENCES users(id),
    product_id INTEGER REFERENCES products(id),
    added_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE recommendations (
    id                     SERIAL PRIMARY KEY,
    user_id                INTEGER REFERENCES users(id),
    original_product_id    INTEGER REFERENCES products(id),
    recommended_product_id INTEGER REFERENCES products(id),
    status                 VARCHAR(20) CHECK (status IN ('pending', 'accepted', 'rejected')),
    created_at             TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ─── INDEXES ─────────────────────────────────────────────────

CREATE INDEX idx_products_cat_id      ON products (category_id);
CREATE INDEX idx_products_price_health ON products (price, nutrition_score);

-- ─── VIEW ────────────────────────────────────────────────────

CREATE VIEW health_dashboard AS
SELECT
    u.id       AS user_id,
    u.username,
    COUNT(sl.product_id)   AS total_items,
    AVG(p.nutrition_score) AS avg_health_score,
    SUM(p.price)           AS total_spend
FROM users u
LEFT JOIN shopping_lists sl ON u.id = sl.user_id
LEFT JOIN products p        ON sl.product_id = p.id
GROUP BY u.id, u.username;

-- ─── FUNCTIONS & PROCEDURES ──────────────────────────────────

-- Gets healthier alternatives for a user's shopping list
CREATE OR REPLACE FUNCTION get_recommendations(input_user_id INTEGER)
RETURNS TABLE(original_product_id INTEGER, recommended_product_id INTEGER)
LANGUAGE plpgsql AS $$
BEGIN
    -- Clear stale pending recs
    DELETE FROM recommendations
    WHERE user_id = input_user_id AND status = 'pending';

    -- Insert fresh recommendations
    INSERT INTO recommendations (user_id, original_product_id, recommended_product_id, status)
    SELECT DISTINCT ON (sl.product_id)
        sl.user_id,
        sl.product_id,
        p_alt.id,
        'pending'
    FROM shopping_lists sl
    JOIN products p_orig ON sl.product_id = p_orig.id
    JOIN products p_alt  ON p_orig.category_id = p_alt.category_id
    WHERE sl.user_id = input_user_id
      AND p_alt.id <> p_orig.id
      AND p_alt.nutrition_score < p_orig.nutrition_score
      -- Match on first keyword (e.g. "Onion" matches "Onion")
      AND (
          split_part(p_orig.name, ' ', 1) ILIKE split_part(p_alt.name, ' ', 1)
          OR p_alt.name ILIKE '%' || split_part(p_orig.name, ' ', 1) || '%'
      )
      -- Skip previously rejected items
      AND NOT EXISTS (
          SELECT 1 FROM recommendations r_old
          WHERE r_old.user_id = input_user_id
            AND r_old.recommended_product_id = p_alt.id
            AND r_old.status = 'rejected'
      )
    ORDER BY sl.product_id, p_alt.nutrition_score ASC;

    RETURN QUERY
    SELECT r.original_product_id, r.recommended_product_id
    FROM recommendations r
    WHERE r.user_id = input_user_id AND r.status = 'pending';
END;
$$;

-- Swaps a product in cart and logs the accepted recommendation
CREATE OR REPLACE PROCEDURE accept_recommendation(u_id INTEGER, old_p_id INTEGER, new_p_id INTEGER)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE shopping_lists
    SET product_id = new_p_id
    WHERE user_id = u_id AND product_id = old_p_id;

    INSERT INTO recommendations (user_id, original_product_id, recommended_product_id, status)
    VALUES (u_id, old_p_id, new_p_id, 'accepted');
END;
$$;

-- Logs a rejected recommendation so it won't be suggested again
CREATE OR REPLACE PROCEDURE reject_recommendation(u_id INTEGER, p_id INTEGER, alt_id INTEGER)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO recommendations (user_id, original_product_id, recommended_product_id, status)
    VALUES (u_id, p_id, alt_id, 'rejected');
END;
$$;