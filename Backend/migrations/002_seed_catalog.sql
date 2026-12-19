WITH requested_categories(name_ar, name_en, sort_order) AS (
  VALUES
    ('شموع'::varchar, 'Candles'::varchar, 1),
    ('ريزن وقلادات'::varchar, 'Resin & Necklaces'::varchar, 2),
    ('صابون'::varchar, 'Soap'::varchar, 3),
    ('شوكولاتة'::varchar, 'Chocolate'::varchar, 4)
), inserted_categories AS (
  INSERT INTO categories (name_ar, name_en, sort_order, is_active)
  SELECT name_ar, name_en, sort_order, true
  FROM requested_categories
  ON CONFLICT (name_ar) DO NOTHING
  RETURNING id, name_ar
), all_categories AS (
  SELECT id, name_ar FROM inserted_categories
  UNION ALL
  SELECT c.id, c.name_ar
  FROM categories c
  JOIN requested_categories r USING (name_ar)
  WHERE NOT EXISTS (
    SELECT 1 FROM inserted_categories i WHERE i.name_ar = c.name_ar
  )
), requested_products(category_ar, name_ar, description_ar, price, stock, is_featured) AS (
  VALUES
    ('شموع'::varchar, 'شمعة لافندر'::varchar, 'شمعة يدوية برائحة اللافندر، مدة الاحتراق 40 ساعة'::text, 4500.00::numeric, 20, true),
    ('ريزن وقلادات'::varchar, 'قلادة ريزن ورد'::varchar, 'قلادة ريزن بتصميم وردة داخلية'::text, 6500.00::numeric, 10, true),
    ('صابون'::varchar, 'صابون طبيعي بالعسل'::varchar, 'صابون يدوي بالعسل الطبيعي وزيت الزيتون'::text, 2000.00::numeric, 30, false),
    ('شوكولاتة'::varchar, 'علبة شوكولاتة فاخرة'::varchar, 'تشكيلة شوكولاتة بلجيكية فاخرة في علبة هدية'::text, 8000.00::numeric, 15, true)
)
INSERT INTO products (category_id, name_ar, description_ar, price, stock, images, is_featured, is_active)
SELECT c.id, p.name_ar, p.description_ar, p.price, p.stock, '{}'::text[], p.is_featured, true
FROM requested_products p
JOIN all_categories c ON c.name_ar = p.category_ar
WHERE NOT EXISTS (
  SELECT 1 FROM products existing WHERE existing.name_ar = p.name_ar
);
