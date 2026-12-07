-- =====================================================================
-- khabonow_vendor_file_generator.sql  (STAND-IN, not the official course file)
-- Plays QuickRider Logistics: writes vendor files into the stage.
-- Run each PART once, as the role that owns KHABONOW_DB (e.g. ACCOUNTADMIN/SYSADMIN),
-- after 01_setup.sql has created KHABONOW_DB.LANDING.VENDOR_DROP.
-- Uses COPY INTO <stage> (unloading) to create the files; no local files needed.
--
-- Expected after PART 1 + your loads:  ORDERS_RAW 47 · DELIVERIES_RAW 31 · ORDERS_REJECTED 3
--   ORDERS_CURATED 47 · CANCELLED 4, DELIVERED 29, OUT_FOR_DELIVERY 9, PLACED 1, PREPARING 4
--   delivered revenue 20790.00
-- Expected after PART 2:  ORDERS_RAW 96 · DELIVERIES_RAW 54 · ORDERS_CURATED 63 (0 duplicates)
--   CANCELLED 9, DELIVERED 51, OUT_FOR_DELIVERY 2, PREPARING 1 · revenue 39060.00
--   order 1003 = DELIVERED · order 1044 amount = 640.00 · KPI view = 8 rows
-- =====================================================================


-- =====================================================================
-- PART 1 · 1 December drop (run at M1)
--   3 order CSVs (50 rows: 47 good, 3 malformed) + 1 deliveries file
--   (one JSON object per line, 31 deliveries)
-- =====================================================================

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/orders/2026-12-01/orders_2026-12-01_part1.csv
FROM (
  SELECT column2 AS "order_id,customer_id,restaurant,city,order_ts,status,amount,updated_ts"
  FROM VALUES
    (1, '1001,C003,Burger Lab,Chattogram,2026-12-01 18:00:00,DELIVERED,620.00,2026-12-01 18:59:00'),
    (2, '1002,C007,Fuchka Corner,Sylhet,2026-12-01 12:40:00,DELIVERED,630.00,2026-12-01 13:19:00'),
    (3, '1003,C016,"Pizza Point, Banani",Dhaka,2026-12-01 16:50:00,DELIVERED,1040.00,2026-12-01 17:42:00'),
    (4, '1004,C011,Chui Jhal House,Khulna,2026-12-01 20:25:00,CANCELLED,1140.00,2026-12-01 20:36:00'),
    (5, '1005,C007,Kacchi Bhai,Dhaka,2026-12-01 18:50:00,DELIVERED,790.00,2026-12-01 20:01:00'),
    (6, '1006,C002,Barcode Cafe,Chattogram,2026-12-01 13:50:00,DELIVERED,1080.00,2026-12-01 14:53:00'),
    (7, '1007,C014,Panshi Restaurant,Sylhet,2026-12-01 12:25:00,DELIVERED,320.00,2026-12-01 13:22:00'),
    (8, '1008,C018,Chui Jhal House,Khulna,2026-12-01 14:40:00,DELIVERED,460.00,2026-12-01 15:38:00'),
    (9, '1009,C019,Sultans Dine,Dhaka,2026-12-01 13:45:00,CANCELLED,1160.00,2026-12-01 13:52:00'),
    (10, '1010,C010,Barcode Cafe,Chattogram,2026-12-01 19:55:00,PREPARING,1260.00,2026-12-01 20:07:00'),
    (11, '1011,C018,Panshi Restaurant,Sylhet,2026-12-01 16:40:00,DELIVERED,450.00,2026-12-01 17:41:00'),
    (12, '1012,C013,Rupsha Grill,Khulna,2026-12-01 19:05:00,DELIVERED,300.00,2026-12-01 19:42:00'),
    (13, '1013,C005,Star Kabab,Dhaka,2026-12-01 19:40:00,DELIVERED,1330.00,2026-12-01 20:21:00'),
    (14, '1014,C014,Barcode Cafe,Chattogram,2026-12-01 19:50:00,PREPARING,570.00,2026-12-01 19:55:00'),
    (15, '1015,C013,Fuchka Corner,Sylhet,2026-12-01 12:10:00,OUT_FOR_DELIVERY,1330.00,2026-12-01 12:35:00'),
    (16, '1016,C020,Chui Jhal House,Khulna,2026-12-01 18:10:00,DELIVERED,980.00,2026-12-01 19:15:00')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = CSV COMPRESSION = NONE FIELD_DELIMITER = NONE
               FIELD_OPTIONALLY_ENCLOSED_BY = NONE ESCAPE_UNENCLOSED_FIELD = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/orders/2026-12-01/orders_2026-12-01_part2.csv
FROM (
  SELECT column2 AS "order_id,customer_id,restaurant,city,order_ts,status,amount,updated_ts"
  FROM VALUES
    (1, '1017,C014,Sultans Dine,Dhaka,2026-12-01 12:00:00,PLACED,1400.00,2026-12-01 12:11:00'),
    (2, '1030,C005,Barcode Cafe,Chattogram,2026-12-01 16:30:00,DELIVERED,770.00,2026-12-01 17:20:00'),
    (3, '1020,C001,Chui Jhal House,Khulna,2026-12-01 12:45:00,DELIVERED,820.00,2026-12-01 13:47:00'),
    (4, '1024,C018,Rupsha Grill,Khulna,2026-12-01 18:25:00,OUT_FOR_DELIVERY,570.00,2026-12-01 19:02:00'),
    (5, '1027,C014,Panshi Restaurant,Sylhet,2026-12-01 18:30:00,DELIVERED,710.00,2026-12-01 19:08:00'),
    (6, '1028,C012,Chui Jhal House,Khulna,2026-12-01 19:55:00,DELIVERED,940.00,2026-12-01 20:30:00'),
    (7, '1018,C014,Barcode Cafe,Chattogram,2026-12-01 12:50:00,DELIVERED,640.00,2026-12-01 13:28:00'),
    (8, '1026,C018,Mezbani House,Chattogram,2026-12-01 21:30:00,OUT_FOR_DELIVERY,730.00,2026-12-01 21:55:00'),
    (9, '1029,C005,"Pizza Point, Banani",Dhaka,2026-12-01 21:00:00,CANCELLED,1340.00,2026-12-01 21:13:00'),
    (10, '1023,C003,Panshi Restaurant,Sylhet,2026-12-01 16:20:00,DELIVERED,1020.00,2026-12-01 16:56:00'),
    (11, '1031,C017,Panshi Restaurant,Sylhet,2026-12-01 14:40:00,DELIVERED,470.00,2026-12-01 15:18:00'),
    (12, '1019,C006,Panshi Restaurant,Sylhet,2026-12-01 12:20:00,OUT_FOR_DELIVERY,320.00,2026-12-01 12:47:00'),
    (13, '1021,C003,Star Kabab,Dhaka,2026-12-01 18:15:00,DELIVERED,890.00,2026-12-01 19:09:00'),
    (14, '1022,C004,Barcode Cafe,Chattogram,2026-12-01 21:20:00,DELIVERED,800.00,2026-12-01 22:06:00'),
    (15, '1025,C008,Sultans Dine,Dhaka,2026-12-01 15:25:00,DELIVERED,300.00,2026-12-01 16:10:00'),
    (16, '1032,C016,Khulna Biryani,Khulna,2026-12-01 12:25:00,OUT_FOR_DELIVERY,1030.00,2026-12-01 12:50:00'),
    (17, '1047,C013,Rupsha Grill,Khulna,2026-12-01 13:35:00,DELIVERED,N/A,2026-12-01 14:29:00')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = CSV COMPRESSION = NONE FIELD_DELIMITER = NONE
               FIELD_OPTIONALLY_ENCLOSED_BY = NONE ESCAPE_UNENCLOSED_FIELD = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/orders/2026-12-01/orders_2026-12-01_part3.csv
FROM (
  SELECT column2 AS "order_id,customer_id,restaurant,city,order_ts,status,amount,updated_ts"
  FROM VALUES
    (1, '1039,C019,Pach Bhai,Sylhet,2026-12-01 13:00:00,CANCELLED,1490.00,2026-12-01 13:15:00'),
    (2, '1050,C013,Pach Bhai,Sylhet,2026-12-01 25:00:00,DELIVERED,300.00,2026-12-01 16:07:00'),
    (3, '1040,C010,Rupsha Grill,Khulna,2026-12-01 20:10:00,OUT_FOR_DELIVERY,1000.00,2026-12-01 20:40:00'),
    (4, '1041,C017,Sultans Dine,Dhaka,2026-12-01 21:10:00,OUT_FOR_DELIVERY,840.00,2026-12-01 21:45:00'),
    (5, '1045,C012,Star Kabab,Dhaka,2026-12-01 19:40:00,DELIVERED,730.00,2026-12-01 20:34:00'),
    (6, '1036,C003,Khulna Biryani,Khulna,2026-12-01 16:00:00,DELIVERED,1130.00,2026-12-01 16:55:00'),
    (7, '1043,C008,Panshi Restaurant,Sylhet,2026-12-01 13:10:00,DELIVERED,630.00,2026-12-01 14:16:00'),
    (8, '1048,C005,Pach Bhai,Sylhet,2026-12-01 16:30:00,PREPARING,900.00,2026-12-01 16:50:00'),
    (9, '1034,C005,Barcode Cafe,Chattogram,2026-12-01 12:55:00,PREPARING,1200.00,2026-12-01 13:14:00'),
    (10, '1037,C012,Star Kabab,Dhaka,2026-12-01 21:40:00,DELIVERED,860.00,2026-12-01 22:30:00'),
    (11, '1042,C016,Barcode Cafe,Chattogram,2026-12-01 13:20:00,OUT_FOR_DELIVERY,610.00,2026-12-01 13:55:00'),
    (12, '1O49,C018,Mezbani House,Chattogram,2026-12-01 20:10:00,CANCELLED,1370.00,2026-12-01 20:22:00'),
    (13, '1046,C015,Mezbani House,Chattogram,2026-12-01 19:50:00,DELIVERED,620.00,2026-12-01 20:34:00'),
    (14, '1044,C001,Rupsha Grill,Khulna,2026-12-01 13:50:00,DELIVERED,600.00,2026-12-01 15:02:00'),
    (15, '1033,C008,Star Kabab,Dhaka,2026-12-01 13:35:00,OUT_FOR_DELIVERY,580.00,2026-12-01 14:00:00'),
    (16, '1038,C019,Burger Lab,Chattogram,2026-12-01 16:00:00,DELIVERED,470.00,2026-12-01 16:57:00'),
    (17, '1035,C011,Pach Bhai,Sylhet,2026-12-01 15:35:00,DELIVERED,390.00,2026-12-01 16:47:00')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = CSV COMPRESSION = NONE FIELD_DELIMITER = NONE
               FIELD_OPTIONALLY_ENCLOSED_BY = NONE ESCAPE_UNENCLOSED_FIELD = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/deliveries/2026-12-01/deliveries_2026-12-01.json
FROM (
  SELECT PARSE_JSON(column2)
  FROM VALUES
    (1, '{"order_id": 1001, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 18:22:00", "dropoff_ts": "2026-12-01 18:59:00", "distance_km": 1.8, "items": [{"sku": "FRIES", "qty": 1, "price": 150}, {"sku": "BEEF_BURGER", "qty": 1, "price": 350}, {"sku": "SHAKE", "qty": 3, "price": 220}], "rating": 4}'),
    (2, '{"order_id": 1002, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 12:45:00", "dropoff_ts": "2026-12-01 13:19:00", "distance_km": 2.5, "items": [{"sku": "KABAB_PLATTER", "qty": 3, "price": 480}, {"sku": "SHAKE", "qty": 2, "price": 220}, {"sku": "BEEF_BURGER", "qty": 1, "price": 350}], "rating": 3, "comment": "Missing sauce"}'),
    (3, '{"order_id": 1003, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 17:18:00", "dropoff_ts": "2026-12-01 17:42:00", "distance_km": 7.4, "items": [{"sku": "FRIES", "qty": 3, "price": 150}, {"sku": "LASSI", "qty": 2, "price": 100}, {"sku": "BEEF_BURGER", "qty": 1, "price": 350}, {"sku": "NAAN", "qty": 3, "price": 40}]}'),
    (4, '{"order_id": 1005, "rider": {"id": "R02", "name": "Karim", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 19:45:00", "dropoff_ts": "2026-12-01 20:01:00", "distance_km": 1.5, "items": [{"sku": "FUCHKA", "qty": 1, "price": 120}, {"sku": "FIRNI", "qty": 2, "price": 80}, {"sku": "LASSI", "qty": 3, "price": 100}], "rating": 2}'),
    (5, '{"order_id": 1006, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 14:28:00", "dropoff_ts": "2026-12-01 14:53:00", "distance_km": 9.0, "items": [{"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "MEZBANI_BEEF", "qty": 1, "price": 450}], "rating": 2}'),
    (6, '{"order_id": 1007, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 12:36:00", "dropoff_ts": "2026-12-01 13:22:00", "distance_km": 2.4, "items": [{"sku": "FRIES", "qty": 1, "price": 150}, {"sku": "NAAN", "qty": 3, "price": 40}], "rating": 2, "comment": "Food was hot"}'),
    (7, '{"order_id": 1008, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 15:04:00", "dropoff_ts": "2026-12-01 15:38:00", "distance_km": 2.8, "items": [{"sku": "KABAB_PLATTER", "qty": 1, "price": 480}, {"sku": "KACCHI", "qty": 1, "price": 420}], "rating": 5, "comment": "Rider was polite"}'),
    (8, '{"order_id": 1011, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 16:56:00", "dropoff_ts": "2026-12-01 17:41:00", "distance_km": 5.5, "items": [{"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "KACCHI", "qty": 1, "price": 420}, {"sku": "BEEF_BURGER", "qty": 3, "price": 350}, {"sku": "FRIES", "qty": 3, "price": 150}]}'),
    (9, '{"order_id": 1012, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 19:17:00", "dropoff_ts": "2026-12-01 19:42:00", "distance_km": 7.6, "items": [{"sku": "NAAN", "qty": 1, "price": 40}, {"sku": "CHOTPOTI", "qty": 2, "price": 110}, {"sku": "KABAB_PLATTER", "qty": 2, "price": 480}], "rating": 3, "comment": "Rider was polite"}'),
    (10, '{"order_id": 1013, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 19:58:00", "dropoff_ts": "2026-12-01 20:21:00", "distance_km": 3.3, "items": [{"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "KACCHI", "qty": 1, "price": 420}, {"sku": "SHAKE", "qty": 2, "price": 220}, {"sku": "FIRNI", "qty": 1, "price": 80}], "rating": 2}'),
    (11, '{"order_id": 1016, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 18:37:00", "dropoff_ts": "2026-12-01 19:15:00", "distance_km": 4.3, "items": [{"sku": "NAAN", "qty": 1, "price": 40}, {"sku": "CHOTPOTI", "qty": 3, "price": 110}, {"sku": "BIRYANI", "qty": 1, "price": 380}], "rating": 4}'),
    (12, '{"order_id": 1018, "rider": {"id": "R05", "name": "Rafiq", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 13:02:00", "dropoff_ts": "2026-12-01 13:28:00", "distance_km": 4.2, "items": [{"sku": "MEZBANI_BEEF", "qty": 2, "price": 450}], "rating": 5, "comment": "Late but tasty"}'),
    (13, '{"order_id": 1020, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 13:15:00", "dropoff_ts": "2026-12-01 13:47:00", "distance_km": 7.8, "items": [{"sku": "LASSI", "qty": 2, "price": 100}, {"sku": "CHUI_JHAL_BEEF", "qty": 3, "price": 520}], "rating": 3, "comment": "Fast delivery"}'),
    (14, '{"order_id": 1021, "rider": {"id": "R05", "name": "Rafiq", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 18:25:00", "dropoff_ts": "2026-12-01 19:09:00", "distance_km": 9.3, "items": [{"sku": "SHAKE", "qty": 1, "price": 220}, {"sku": "FRIES", "qty": 3, "price": 150}, {"sku": "CHOTPOTI", "qty": 1, "price": 110}, {"sku": "BORHANI", "qty": 2, "price": 90}], "rating": 4}'),
    (15, '{"order_id": 1022, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 21:33:00", "dropoff_ts": "2026-12-01 22:06:00", "distance_km": 8.8, "items": [{"sku": "KACCHI", "qty": 3, "price": 420}, {"sku": "BEEF_BURGER", "qty": 2, "price": 350}, {"sku": "CHOTPOTI", "qty": 1, "price": 110}]}'),
    (16, '{"order_id": 1023, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 16:09:00", "dropoff_ts": "2026-12-01 16:56:00", "distance_km": 6.0, "items": [{"sku": "BIRYANI", "qty": 2, "price": 380}, {"sku": "LASSI", "qty": 3, "price": 100}], "rating": 5}'),
    (17, '{"order_id": 1025, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 15:30:00", "dropoff_ts": "2026-12-01 16:10:00", "distance_km": 6.6, "items": [{"sku": "SHAKE", "qty": 2, "price": 220}, {"sku": "FUCHKA", "qty": 2, "price": 120}, {"sku": "FIRNI", "qty": 3, "price": 80}, {"sku": "BIRYANI", "qty": 3, "price": 380}], "rating": 3}'),
    (18, '{"order_id": 1027, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 18:22:00", "dropoff_ts": "2026-12-01 19:08:00", "distance_km": 5.1, "items": [{"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "FRIES", "qty": 3, "price": 150}, {"sku": "CHOTPOTI", "qty": 2, "price": 110}]}'),
    (19, '{"order_id": 1028, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 20:07:00", "dropoff_ts": "2026-12-01 20:30:00", "distance_km": 5.8, "items": [{"sku": "MEZBANI_BEEF", "qty": 3, "price": 450}, {"sku": "KACCHI", "qty": 2, "price": 420}]}'),
    (20, '{"order_id": 1030, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 16:37:00", "dropoff_ts": "2026-12-01 17:20:00", "distance_km": 8.4, "items": [{"sku": "BIRYANI", "qty": 2, "price": 380}, {"sku": "BEEF_BURGER", "qty": 3, "price": 350}], "rating": 2}'),
    (21, '{"order_id": 1031, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 14:46:00", "dropoff_ts": "2026-12-01 15:18:00", "distance_km": 3.7, "items": [{"sku": "KABAB_PLATTER", "qty": 3, "price": 480}, {"sku": "SHAKE", "qty": 3, "price": 220}, {"sku": "FUCHKA", "qty": 2, "price": 120}]}'),
    (22, '{"order_id": 1035, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 16:29:00", "dropoff_ts": "2026-12-01 16:47:00", "distance_km": 8.0, "items": [{"sku": "CHOTPOTI", "qty": 1, "price": 110}, {"sku": "NAAN", "qty": 3, "price": 40}, {"sku": "BORHANI", "qty": 2, "price": 90}], "rating": 3, "comment": "Fast delivery"}'),
    (23, '{"order_id": 1036, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 16:15:00", "dropoff_ts": "2026-12-01 16:55:00", "distance_km": 1.2, "items": [{"sku": "CHUI_JHAL_BEEF", "qty": 2, "price": 520}, {"sku": "KABAB_PLATTER", "qty": 3, "price": 480}, {"sku": "BORHANI", "qty": 2, "price": 90}, {"sku": "BEEF_BURGER", "qty": 2, "price": 350}], "rating": 3, "comment": "Late but tasty"}'),
    (24, '{"order_id": 1037, "rider": {"id": "R01", "name": "Rahim", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 21:55:00", "dropoff_ts": "2026-12-01 22:30:00", "distance_km": 9.3, "items": [{"sku": "CHUI_JHAL_BEEF", "qty": 1, "price": 520}], "rating": 2}'),
    (25, '{"order_id": 1038, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 16:26:00", "dropoff_ts": "2026-12-01 16:57:00", "distance_km": 4.3, "items": [{"sku": "PIZZA_M", "qty": 3, "price": 650}, {"sku": "KACCHI", "qty": 3, "price": 420}, {"sku": "BEEF_BURGER", "qty": 1, "price": 350}, {"sku": "BIRYANI", "qty": 3, "price": 380}]}'),
    (26, '{"order_id": 1043, "rider": {"id": "R08", "name": "Habib", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 13:51:00", "dropoff_ts": "2026-12-01 14:16:00", "distance_km": 3.2, "items": [{"sku": "BORHANI", "qty": 2, "price": 90}, {"sku": "FIRNI", "qty": 1, "price": 80}, {"sku": "FUCHKA", "qty": 3, "price": 120}], "rating": 2}'),
    (27, '{"order_id": 1044, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 14:14:00", "dropoff_ts": "2026-12-01 15:02:00", "distance_km": 1.0, "items": [{"sku": "NAAN", "qty": 3, "price": 40}]}'),
    (28, '{"order_id": 1045, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 19:58:00", "dropoff_ts": "2026-12-01 20:34:00", "distance_km": 6.3, "items": [{"sku": "MEZBANI_BEEF", "qty": 1, "price": 450}, {"sku": "PIZZA_M", "qty": 2, "price": 650}], "rating": 5}'),
    (29, '{"order_id": 1046, "rider": {"id": "R01", "name": "Rahim", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 20:19:00", "dropoff_ts": "2026-12-01 20:34:00", "distance_km": 6.8, "items": [{"sku": "PIZZA_M", "qty": 1, "price": 650}, {"sku": "FUCHKA", "qty": 1, "price": 120}, {"sku": "CHUI_JHAL_BEEF", "qty": 3, "price": 520}], "rating": 4}'),
    (30, '{"order_id": 1047, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 14:02:00", "dropoff_ts": "2026-12-01 14:29:00", "distance_km": 7.3, "items": [{"sku": "CHOTPOTI", "qty": 2, "price": 110}, {"sku": "FRIES", "qty": 3, "price": 150}, {"sku": "NAAN", "qty": 3, "price": 40}, {"sku": "BORHANI", "qty": 1, "price": 90}]}'),
    (31, '{"order_id": 1050, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 15:39:00", "dropoff_ts": "2026-12-01 16:07:00", "distance_km": 2.7, "items": [{"sku": "PIZZA_M", "qty": 2, "price": 650}, {"sku": "FUCHKA", "qty": 2, "price": 120}, {"sku": "BORHANI", "qty": 2, "price": 90}, {"sku": "FIRNI", "qty": 3, "price": 80}], "rating": 2, "comment": "Late but tasty"}')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = JSON COMPRESSION = NONE)
SINGLE = TRUE OVERWRITE = TRUE;

ALTER STAGE KHABONOW_DB.LANDING.VENDOR_DROP REFRESH;
LIST @KHABONOW_DB.LANDING.VENDOR_DROP;


-- =====================================================================
-- PART 2 · 2 December drop (run at M5 only!)
--   new order events (33 rows: new orders, corrections, a late event),
--   a re-sent copy of yesterday's part1 under a new name,
--   and deliveries as ONE JSON ARRAY (23 deliveries, incl. 3 re-sent ones)
-- =====================================================================

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/orders/2026-12-02/orders_2026-12-02_part1.csv
FROM (
  SELECT column2 AS "order_id,customer_id,restaurant,city,order_ts,status,amount,updated_ts"
  FROM VALUES
    (1, '1060,C014,Barcode Cafe,Chattogram,2026-12-02 19:55:00,DELIVERED,1140.00,2026-12-02 20:50:00'),
    (2, '1051,C004,"Pizza Point, Banani",Dhaka,2026-12-02 12:25:00,DELIVERED,1100.00,2026-12-02 13:20:00'),
    (3, '1058,C019,Khulna Biryani,Khulna,2026-12-02 14:35:00,DELIVERED,1220.00,2026-12-02 15:20:00'),
    (4, '1048,C005,Pach Bhai,Sylhet,2026-12-01 16:30:00,DELIVERED,900.00,2026-12-01 17:12:00'),
    (5, '1059,C016,Kacchi Bhai,Dhaka,2026-12-02 17:00:00,DELIVERED,940.00,2026-12-02 17:52:00'),
    (6, '1003,C016,"Pizza Point, Banani",Dhaka,2026-12-01 16:50:00,PREPARING,1040.00,2026-12-01 17:02:00'),
    (7, '1042,C016,Barcode Cafe,Chattogram,2026-12-01 13:20:00,DELIVERED,610.00,2026-12-01 14:21:00'),
    (8, '1053,C008,Pach Bhai,Sylhet,2026-12-02 21:25:00,DELIVERED,380.00,2026-12-02 22:30:00'),
    (9, '1054,C002,Khulna Biryani,Khulna,2026-12-02 11:45:00,PREPARING,970.00,2026-12-02 11:55:00'),
    (10, '1044,C001,Rupsha Grill,Khulna,2026-12-01 13:50:00,DELIVERED,640.00,2026-12-01 15:32:00'),
    (11, '1014,C014,Barcode Cafe,Chattogram,2026-12-01 19:50:00,DELIVERED,570.00,2026-12-01 20:11:00'),
    (12, '1050,C013,Pach Bhai,Sylhet,2026-12-01 15:00:00,DELIVERED,300.00,2026-12-01 16:07:00'),
    (13, '1024,C018,Rupsha Grill,Khulna,2026-12-01 18:25:00,DELIVERED,570.00,2026-12-01 19:18:00'),
    (14, '1062,C009,Chui Jhal House,Khulna,2026-12-02 17:05:00,DELIVERED,790.00,2026-12-02 17:48:00'),
    (15, '1026,C018,Mezbani House,Chattogram,2026-12-01 21:30:00,DELIVERED,730.00,2026-12-01 22:14:00'),
    (16, '1055,C008,"Pizza Point, Banani",Dhaka,2026-12-02 14:10:00,DELIVERED,430.00,2026-12-02 14:50:00'),
    (17, '1019,C006,Panshi Restaurant,Sylhet,2026-12-01 12:20:00,DELIVERED,320.00,2026-12-01 13:21:00'),
    (18, '1041,C017,Sultans Dine,Dhaka,2026-12-01 21:10:00,DELIVERED,840.00,2026-12-01 22:06:00'),
    (19, '1051,C004,"Pizza Point, Banani",Dhaka,2026-12-02 12:25:00,PLACED,1100.00,2026-12-02 12:26:00'),
    (20, '1033,C008,Star Kabab,Dhaka,2026-12-01 13:35:00,CANCELLED,580.00,2026-12-01 14:17:00'),
    (21, '1049,C018,Mezbani House,Chattogram,2026-12-01 20:10:00,CANCELLED,1370.00,2026-12-01 20:22:00'),
    (22, '1010,C010,Barcode Cafe,Chattogram,2026-12-01 19:55:00,DELIVERED,1260.00,2026-12-01 20:42:00'),
    (23, '1063,C001,Sultans Dine,Dhaka,2026-12-02 20:20:00,OUT_FOR_DELIVERY,1290.00,2026-12-02 20:48:00'),
    (24, '1032,C016,Khulna Biryani,Khulna,2026-12-01 12:25:00,DELIVERED,1030.00,2026-12-01 13:21:00'),
    (25, '1052,C011,Mezbani House,Chattogram,2026-12-02 21:45:00,DELIVERED,900.00,2026-12-02 22:59:00'),
    (26, '1040,C010,Rupsha Grill,Khulna,2026-12-01 20:10:00,DELIVERED,1000.00,2026-12-01 21:00:00'),
    (27, '1052,C011,Mezbani House,Chattogram,2026-12-02 21:45:00,PLACED,900.00,2026-12-02 21:46:00'),
    (28, '1056,C019,Burger Lab,Chattogram,2026-12-02 21:25:00,CANCELLED,1200.00,2026-12-02 21:33:00'),
    (29, '1047,C013,Rupsha Grill,Khulna,2026-12-01 13:35:00,DELIVERED,520.00,2026-12-01 14:29:00'),
    (30, '1017,C014,Sultans Dine,Dhaka,2026-12-01 12:00:00,DELIVERED,1400.00,2026-12-01 12:32:00'),
    (31, '1034,C005,Barcode Cafe,Chattogram,2026-12-01 12:55:00,CANCELLED,1200.00,2026-12-01 13:34:00'),
    (32, '1061,C003,Panshi Restaurant,Sylhet,2026-12-02 16:50:00,CANCELLED,1150.00,2026-12-02 17:11:00'),
    (33, '1057,C013,Panshi Restaurant,Sylhet,2026-12-02 17:00:00,DELIVERED,1280.00,2026-12-02 17:45:00')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = CSV COMPRESSION = NONE FIELD_DELIMITER = NONE
               FIELD_OPTIONALLY_ENCLOSED_BY = NONE ESCAPE_UNENCLOSED_FIELD = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/orders/2026-12-02/orders_2026-12-01_part1_resend.csv
FROM (
  SELECT column2 AS "order_id,customer_id,restaurant,city,order_ts,status,amount,updated_ts"
  FROM VALUES
    (1, '1001,C003,Burger Lab,Chattogram,2026-12-01 18:00:00,DELIVERED,620.00,2026-12-01 18:59:00'),
    (2, '1002,C007,Fuchka Corner,Sylhet,2026-12-01 12:40:00,DELIVERED,630.00,2026-12-01 13:19:00'),
    (3, '1003,C016,"Pizza Point, Banani",Dhaka,2026-12-01 16:50:00,DELIVERED,1040.00,2026-12-01 17:42:00'),
    (4, '1004,C011,Chui Jhal House,Khulna,2026-12-01 20:25:00,CANCELLED,1140.00,2026-12-01 20:36:00'),
    (5, '1005,C007,Kacchi Bhai,Dhaka,2026-12-01 18:50:00,DELIVERED,790.00,2026-12-01 20:01:00'),
    (6, '1006,C002,Barcode Cafe,Chattogram,2026-12-01 13:50:00,DELIVERED,1080.00,2026-12-01 14:53:00'),
    (7, '1007,C014,Panshi Restaurant,Sylhet,2026-12-01 12:25:00,DELIVERED,320.00,2026-12-01 13:22:00'),
    (8, '1008,C018,Chui Jhal House,Khulna,2026-12-01 14:40:00,DELIVERED,460.00,2026-12-01 15:38:00'),
    (9, '1009,C019,Sultans Dine,Dhaka,2026-12-01 13:45:00,CANCELLED,1160.00,2026-12-01 13:52:00'),
    (10, '1010,C010,Barcode Cafe,Chattogram,2026-12-01 19:55:00,PREPARING,1260.00,2026-12-01 20:07:00'),
    (11, '1011,C018,Panshi Restaurant,Sylhet,2026-12-01 16:40:00,DELIVERED,450.00,2026-12-01 17:41:00'),
    (12, '1012,C013,Rupsha Grill,Khulna,2026-12-01 19:05:00,DELIVERED,300.00,2026-12-01 19:42:00'),
    (13, '1013,C005,Star Kabab,Dhaka,2026-12-01 19:40:00,DELIVERED,1330.00,2026-12-01 20:21:00'),
    (14, '1014,C014,Barcode Cafe,Chattogram,2026-12-01 19:50:00,PREPARING,570.00,2026-12-01 19:55:00'),
    (15, '1015,C013,Fuchka Corner,Sylhet,2026-12-01 12:10:00,OUT_FOR_DELIVERY,1330.00,2026-12-01 12:35:00'),
    (16, '1016,C020,Chui Jhal House,Khulna,2026-12-01 18:10:00,DELIVERED,980.00,2026-12-01 19:15:00')
  ORDER BY column1
)
FILE_FORMAT = (TYPE = CSV COMPRESSION = NONE FIELD_DELIMITER = NONE
               FIELD_OPTIONALLY_ENCLOSED_BY = NONE ESCAPE_UNENCLOSED_FIELD = NONE)
HEADER = TRUE SINGLE = TRUE OVERWRITE = TRUE;

COPY INTO @KHABONOW_DB.LANDING.VENDOR_DROP/deliveries/2026-12-02/deliveries_2026-12-02.json
FROM (
  SELECT ARRAY_AGG(PARSE_JSON(column2)) WITHIN GROUP (ORDER BY column1)
  FROM VALUES
    (1, '{"order_id": 1016, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 18:37:00", "dropoff_ts": "2026-12-01 19:15:00", "distance_km": 4.3, "items": [{"sku": "NAAN", "qty": 1, "price": 40}, {"sku": "CHOTPOTI", "qty": 3, "price": 110}, {"sku": "BIRYANI", "qty": 1, "price": 380}], "rating": 4}'),
    (2, '{"order_id": 1027, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 18:22:00", "dropoff_ts": "2026-12-01 19:08:00", "distance_km": 5.1, "items": [{"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "FRIES", "qty": 3, "price": 150}, {"sku": "CHOTPOTI", "qty": 2, "price": 110}]}'),
    (3, '{"order_id": 1042, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 13:57:00", "dropoff_ts": "2026-12-01 14:21:00", "distance_km": 8.0, "items": [{"sku": "MEZBANI_BEEF", "qty": 2, "price": 450}, {"sku": "FRIES", "qty": 2, "price": 150}, {"sku": "BIRYANI", "qty": 2, "price": 380}], "rating": 4}'),
    (4, '{"order_id": 1058, "rider": {"id": "R08", "name": "Habib", "vehicle": "scooter"}, "pickup_ts": "2026-12-02 14:33:00", "dropoff_ts": "2026-12-02 15:20:00", "distance_km": 7.9, "items": [{"sku": "BEEF_BURGER", "qty": 2, "price": 350}, {"sku": "MEZBANI_BEEF", "qty": 3, "price": 450}, {"sku": "CHUI_JHAL_BEEF", "qty": 3, "price": 520}, {"sku": "FIRNI", "qty": 1, "price": 80}], "rating": 5}'),
    (5, '{"order_id": 1014, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 19:47:00", "dropoff_ts": "2026-12-01 20:11:00", "distance_km": 2.2, "items": [{"sku": "BIRYANI", "qty": 2, "price": 380}, {"sku": "BORHANI", "qty": 2, "price": 90}], "rating": 5, "comment": "Rider was polite"}'),
    (6, '{"order_id": 1062, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 17:23:00", "dropoff_ts": "2026-12-02 17:48:00", "distance_km": 1.3, "items": [{"sku": "SHAKE", "qty": 2, "price": 220}]}'),
    (7, '{"order_id": 1040, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 20:36:00", "dropoff_ts": "2026-12-01 21:00:00", "distance_km": 5.4, "items": [{"sku": "CHUI_JHAL_BEEF", "qty": 2, "price": 520}, {"sku": "KABAB_PLATTER", "qty": 1, "price": 480}], "rating": 4, "comment": "Late but tasty"}'),
    (8, '{"order_id": 1017, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 11:42:00", "dropoff_ts": "2026-12-01 12:32:00", "distance_km": 1.5, "items": [{"sku": "SHAKE", "qty": 3, "price": 220}, {"sku": "LASSI", "qty": 3, "price": 100}, {"sku": "KABAB_PLATTER", "qty": 3, "price": 480}], "rating": 3}'),
    (9, '{"order_id": 1041, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 21:28:00", "dropoff_ts": "2026-12-01 22:06:00", "distance_km": 5.6, "items": [{"sku": "CHOTPOTI", "qty": 1, "price": 110}, {"sku": "SHAKE", "qty": 1, "price": 220}, {"sku": "PIZZA_M", "qty": 3, "price": 650}], "rating": 2, "comment": "Food was hot"}'),
    (10, '{"order_id": 1026, "rider": {"id": "R02", "name": "Karim", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 21:59:00", "dropoff_ts": "2026-12-01 22:14:00", "distance_km": 9.4, "items": [{"sku": "MEZBANI_BEEF", "qty": 3, "price": 450}, {"sku": "PIZZA_M", "qty": 2, "price": 650}, {"sku": "LASSI", "qty": 1, "price": 100}], "rating": 2}'),
    (11, '{"order_id": 1059, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 17:17:00", "dropoff_ts": "2026-12-02 17:52:00", "distance_km": 5.1, "items": [{"sku": "CHOTPOTI", "qty": 3, "price": 110}, {"sku": "CHUI_JHAL_BEEF", "qty": 3, "price": 520}], "rating": 2, "comment": "Perfect as always"}'),
    (12, '{"order_id": 1032, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 12:57:00", "dropoff_ts": "2026-12-01 13:21:00", "distance_km": 8.5, "items": [{"sku": "BEEF_BURGER", "qty": 1, "price": 350}, {"sku": "KABAB_PLATTER", "qty": 1, "price": 480}, {"sku": "MEZBANI_BEEF", "qty": 1, "price": 450}, {"sku": "SHAKE", "qty": 3, "price": 220}], "rating": 2}'),
    (13, '{"order_id": 1019, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 13:05:00", "dropoff_ts": "2026-12-01 13:21:00", "distance_km": 8.8, "items": [{"sku": "PIZZA_M", "qty": 2, "price": 650}, {"sku": "FUCHKA", "qty": 2, "price": 120}]}'),
    (14, '{"order_id": 1010, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 20:04:00", "dropoff_ts": "2026-12-01 20:42:00", "distance_km": 3.6, "items": [{"sku": "PIZZA_M", "qty": 3, "price": 650}, {"sku": "KACCHI", "qty": 3, "price": 420}, {"sku": "MEZBANI_BEEF", "qty": 2, "price": 450}, {"sku": "KABAB_PLATTER", "qty": 1, "price": 480}], "rating": 5}'),
    (15, '{"order_id": 1024, "rider": {"id": "R04", "name": "Jamal", "vehicle": "scooter"}, "pickup_ts": "2026-12-01 18:32:00", "dropoff_ts": "2026-12-01 19:18:00", "distance_km": 2.9, "items": [{"sku": "SHAKE", "qty": 3, "price": 220}, {"sku": "CHUI_JHAL_BEEF", "qty": 1, "price": 520}, {"sku": "FRIES", "qty": 1, "price": 150}, {"sku": "KABAB_PLATTER", "qty": 3, "price": 480}]}'),
    (16, '{"order_id": 1051, "rider": {"id": "R03", "name": "Sumon", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 12:35:00", "dropoff_ts": "2026-12-02 13:20:00", "distance_km": 3.7, "items": [{"sku": "SHAKE", "qty": 2, "price": 220}, {"sku": "BIRYANI", "qty": 1, "price": 380}, {"sku": "LASSI", "qty": 1, "price": 100}, {"sku": "CHUI_JHAL_BEEF", "qty": 1, "price": 520}], "rating": 3}'),
    (17, '{"order_id": 1055, "rider": {"id": "R06", "name": "Arif", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 14:11:00", "dropoff_ts": "2026-12-02 14:50:00", "distance_km": 8.4, "items": [{"sku": "FIRNI", "qty": 3, "price": 80}, {"sku": "NAAN", "qty": 2, "price": 40}, {"sku": "PIZZA_M", "qty": 3, "price": 650}], "rating": 5, "comment": "Great packaging"}'),
    (18, '{"order_id": 1044, "rider": {"id": "R10", "name": "Milon", "vehicle": "bicycle"}, "pickup_ts": "2026-12-01 14:14:00", "dropoff_ts": "2026-12-01 15:02:00", "distance_km": 1.0, "items": [{"sku": "NAAN", "qty": 3, "price": 40}]}'),
    (19, '{"order_id": 1053, "rider": {"id": "R07", "name": "Tanvir", "vehicle": "bicycle"}, "pickup_ts": "2026-12-02 22:01:00", "dropoff_ts": "2026-12-02 22:30:00", "distance_km": 6.3, "items": [{"sku": "CHOTPOTI", "qty": 2, "price": 110}, {"sku": "PIZZA_M", "qty": 3, "price": 650}]}'),
    (20, '{"order_id": 1052, "rider": {"id": "R05", "name": "Rafiq", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 22:26:00", "dropoff_ts": "2026-12-02 22:59:00", "distance_km": 5.8, "items": [{"sku": "CHUI_JHAL_BEEF", "qty": 1, "price": 520}, {"sku": "CHOTPOTI", "qty": 3, "price": 110}, {"sku": "LASSI", "qty": 2, "price": 100}, {"sku": "MEZBANI_BEEF", "qty": 2, "price": 450}], "rating": 2}'),
    (21, '{"order_id": 1057, "rider": {"id": "R01", "name": "Rahim", "vehicle": "motorbike"}, "pickup_ts": "2026-12-02 17:08:00", "dropoff_ts": "2026-12-02 17:45:00", "distance_km": 5.1, "items": [{"sku": "NAAN", "qty": 1, "price": 40}, {"sku": "MEZBANI_BEEF", "qty": 3, "price": 450}, {"sku": "BORHANI", "qty": 1, "price": 90}], "rating": 5}'),
    (22, '{"order_id": 1048, "rider": {"id": "R09", "name": "Shakil", "vehicle": "motorbike"}, "pickup_ts": "2026-12-01 16:52:00", "dropoff_ts": "2026-12-01 17:12:00", "distance_km": 6.6, "items": [{"sku": "CHUI_JHAL_BEEF", "qty": 1, "price": 520}, {"sku": "KACCHI", "qty": 2, "price": 420}, {"sku": "FIRNI", "qty": 2, "price": 80}], "rating": 4}'),
    (23, '{"order_id": 1060, "rider": {"id": "R08", "name": "Habib", "vehicle": "scooter"}, "pickup_ts": "2026-12-02 20:03:00", "dropoff_ts": "2026-12-02 20:50:00", "distance_km": 5.7, "items": [{"sku": "KACCHI", "qty": 3, "price": 420}, {"sku": "BORHANI", "qty": 3, "price": 90}, {"sku": "CHUI_JHAL_BEEF", "qty": 2, "price": 520}, {"sku": "MEZBANI_BEEF", "qty": 3, "price": 450}], "rating": 3}')
)
FILE_FORMAT = (TYPE = JSON COMPRESSION = NONE)
SINGLE = TRUE OVERWRITE = TRUE;

ALTER STAGE KHABONOW_DB.LANDING.VENDOR_DROP REFRESH;
LIST @KHABONOW_DB.LANDING.VENDOR_DROP;
