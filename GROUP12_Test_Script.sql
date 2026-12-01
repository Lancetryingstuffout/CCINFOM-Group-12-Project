-- =====================================================================================
-- GROUP 12 - Housing and Amelioration Program Management
-- Test script for the "Testing should include..." list in the case
--
-- HOW TO RUN
--   1. Build the database first with GROUP12_Final_DB_Creation_Script.sql.
--   2. Open this file in MySQL Workbench while connected as root.
--   3. Run the whole file with the plain lightning bolt.
--   4. The last result tab is the summary: every row should say PASS.
--      The tab before it lists every test, what was expected, and the
--      database's own message for each refused action.
--
-- WHAT IT DOES
--   Each test calls the same stored procedures the Java app calls.
--     t_works   - the action should succeed
--     t_refused - the action should be refused by the database
--     t_check   - a fact about the saved data should be true
--   Test records use references in the 9xxxx range (HH-90001, HU-90001, ...).
--   They are deleted before and after the run, so the seed data is left as it was.
--
--   The few report calls near the end open their own result tabs so the grid
--   can be shown during the defense; the comment above each one says what to look for.
--
--   Two tests need two people or two logins and cannot run inside one script.
--   They are written out as manual steps at the bottom of this file.
-- =====================================================================================

USE G12_houseaid;
SET @g12_old_safe = @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;

-- -------------------------------------------------------------------------------------
-- Test helpers (dropped again at the end)
-- -------------------------------------------------------------------------------------
DROP TEMPORARY TABLE IF EXISTS test_results;
CREATE TEMPORARY TABLE test_results (
  id        INT AUTO_INCREMENT PRIMARY KEY,
  test_no   VARCHAR(6),
  scenario  VARCHAR(120),
  expected  VARCHAR(10),
  result    VARCHAR(4),
  message   VARCHAR(300)
);

DROP PROCEDURE IF EXISTS t_works;
DROP PROCEDURE IF EXISTS t_refused;
DROP PROCEDURE IF EXISTS t_check;
DROP PROCEDURE IF EXISTS t_cleanup;

DELIMITER $$

-- Runs p_sql and records PASS if it succeeds.
CREATE PROCEDURE t_works(IN p_no VARCHAR(6), IN p_scenario VARCHAR(120), IN p_sql TEXT)
BEGIN
  DECLARE v_failed BOOLEAN DEFAULT FALSE;
  DECLARE v_msg    VARCHAR(300) DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
    SET v_failed = TRUE;
  END;

  SET @t_sql = p_sql;
  PREPARE t_stmt FROM @t_sql;
  IF NOT v_failed THEN
    EXECUTE t_stmt;
    DEALLOCATE PREPARE t_stmt;
  END IF;

  INSERT INTO test_results (test_no, scenario, expected, result, message)
  VALUES (p_no, p_scenario, 'works', IF(v_failed, 'FAIL', 'PASS'), v_msg);
END$$

-- Runs p_sql and records PASS if the database refuses it.
CREATE PROCEDURE t_refused(IN p_no VARCHAR(6), IN p_scenario VARCHAR(120), IN p_sql TEXT)
BEGIN
  DECLARE v_failed BOOLEAN DEFAULT FALSE;
  DECLARE v_msg    VARCHAR(300) DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
    SET v_failed = TRUE;
  END;

  SET @t_sql = p_sql;
  PREPARE t_stmt FROM @t_sql;
  IF NOT v_failed THEN
    EXECUTE t_stmt;
    DEALLOCATE PREPARE t_stmt;
  END IF;

  INSERT INTO test_results (test_no, scenario, expected, result, message)
  VALUES (p_no, p_scenario, 'refused', IF(v_failed, 'PASS', 'FAIL'),
          COALESCE(v_msg, 'It was accepted, but it should have been refused.'));
END$$

-- Records PASS if p_ok is true.
CREATE PROCEDURE t_check(IN p_no VARCHAR(6), IN p_scenario VARCHAR(120), IN p_ok BOOLEAN)
BEGIN
  INSERT INTO test_results (test_no, scenario, expected, result, message)
  VALUES (p_no, p_scenario, 'check', IF(p_ok IS TRUE, 'PASS', 'FAIL'), NULL);
END$$

-- Removes every test record (children first; nothing cascades).
CREATE PROCEDURE t_cleanup()
BEGIN
  DELETE FROM cashreleases   WHERE rel_no LIKE 'RL-2026-90%';
  DELETE FROM inkindreleases WHERE rel_no LIKE 'RL-2026-90%';
  DELETE FROM releases       WHERE rel_no LIKE 'RL-2026-90%';
  DELETE FROM allocations    WHERE alloc_no LIKE 'AL-2026-90%';
  DELETE FROM placementapps  WHERE app_no LIKE 'HA-2026-90%';
  DELETE FROM repairapps     WHERE app_no LIKE 'HA-2026-90%';
  DELETE FROM applications   WHERE app_no LIKE 'HA-2026-90%';
  DELETE FROM housingunits   WHERE unit_no LIKE 'HU-90%';
  DELETE FROM households     WHERE hh_no LIKE 'HH-90%';
END$$

DELIMITER ;

CALL t_cleanup();   -- in case an earlier run stopped halfway


-- =====================================================================================
-- 1. Similar representative names
--    Exact name/address/phone matches are shown to staff first; a genuinely
--    different household can still be registered after confirming.
-- =====================================================================================
CALL t_works  ('1a', 'Register Testerio, Juana',
  "CALL sp_household_create('HH-90001','Testerio','Juana','1 Test St','BG01',4,NULL,NULL,NULL,'2026-09-01',FALSE)");
CALL t_refused('1b', 'Same name again without confirming is stopped for review',
  "CALL sp_household_create('HH-90002','Testerio','Juana','2 Test St','BG01',3,0,'2026-09-01',NULL,'2026-09-01',FALSE)");
CALL t_works  ('1c', 'Same name after staff confirm it is a different household',
  "CALL sp_household_create('HH-90002','Testerio','Juana','2 Test St','BG01',3,0,'2026-09-01',NULL,'2026-09-01',TRUE)");
CALL t_works  ('1d', 'Similar but different name (Juan) registers normally',
  "CALL sp_household_create('HH-90003','Testerio','Juan','3 Test St','BG02',2,12000.50,'2026-08-15','09170000003','2026-09-01',FALSE)");
CALL t_check  ('1e', 'All three similar households exist and stay separate',
  (SELECT COUNT(*) FROM households WHERE rep_last = 'Testerio') = 3);
CALL t_refused('1f', 'Duplicate household reference',
  "CALL sp_household_create('HH-90001','Other','Person','9 Test St','BG01',1,NULL,NULL,NULL,'2026-09-01',TRUE)");
CALL t_refused('1g', 'Badly formatted household reference (must be HH-00000)',
  "CALL sp_household_create('HH-9','Other','Person','9 Test St','BG01',1,NULL,NULL,NULL,'2026-09-01',TRUE)");


-- =====================================================================================
-- 2. Unknown and zero income
-- =====================================================================================
CALL t_check  ('2a', 'Unknown income is stored as blank with no date',
  (SELECT income IS NULL AND incdate IS NULL FROM households WHERE hh_no = 'HH-90001'));
CALL t_check  ('2b', 'Zero income is stored as a known 0 with its date',
  (SELECT income = 0 AND incdate IS NOT NULL FROM households WHERE hh_no = 'HH-90002'));
CALL t_refused('2c', 'Income without its date',
  "CALL sp_household_create('HH-90009','Ibang','Tao','9 Test St','BG01',2,5000,NULL,NULL,'2026-09-01',TRUE)");
CALL t_refused('2d', 'Income date without an amount',
  "CALL sp_household_create('HH-90009','Ibang','Tao','9 Test St','BG01',2,NULL,'2026-09-01',NULL,'2026-09-01',TRUE)");
CALL t_refused('2e', 'Negative income',
  "CALL sp_household_create('HH-90009','Ibang','Tao','9 Test St','BG01',2,-1,'2026-09-01',NULL,'2026-09-01',TRUE)");
CALL t_refused('2f', 'Household size of 0',
  "CALL sp_household_create('HH-90009','Ibang','Tao','9 Test St','BG01',0,NULL,NULL,NULL,'2026-09-01',TRUE)");


-- =====================================================================================
-- 3. Model-inapplicable details and requested future dates
--    Placement and repair details stay in their own stream. A future requested
--    placement date is a plan and is allowed; actual event dates cannot be future.
-- =====================================================================================
CALL t_works  ('3a', 'Placement request with a future requested placement date (a plan)',
  "CALL sp_application_create('HA-2026-90001','HH-90001','2026-09-10','HousingPlacement',4,NULL,NULL,'BG01','1 Test St',CURDATE() + INTERVAL 60 DAY,NULL,NULL)");
CALL t_works  ('3b', 'Placement request with zero income snapshot',
  "CALL sp_application_create('HA-2026-90002','HH-90002','2026-09-10','HousingPlacement',3,0,'2026-09-01','BG01','2 Test St','2026-10-15',NULL,NULL)");
CALL t_works  ('3c', 'Second placement request (used later for a canceled reservation)',
  "CALL sp_application_create('HA-2026-90003','HH-90002','2026-09-11','HousingPlacement',3,0,'2026-09-01','BG01','2 Test St','2026-10-30',NULL,NULL)");
CALL t_works  ('3d', 'Home repair request',
  "CALL sp_application_create('HA-2026-90004','HH-90001','2026-09-12','HomeRepair',4,NULL,NULL,'BG01',NULL,NULL,'TCT-T-0001','Roof repair after typhoon')");
CALL t_works  ('3e', 'Placement request left as Submitted (never approved)',
  "CALL sp_application_create('HA-2026-90005','HH-90002','2026-09-13','HousingPlacement',3,0,'2026-09-01','BG01','2 Test St','2026-12-30',NULL,NULL)");
CALL t_check  ('3f', 'Placement request has placement details and no repair details',
  (SELECT COUNT(*) FROM placementapps WHERE app_no = 'HA-2026-90001') = 1
  AND (SELECT COUNT(*) FROM repairapps WHERE app_no = 'HA-2026-90001') = 0);
CALL t_refused('3g', 'Placement request that also fills repair details',
  "CALL sp_application_create('HA-2026-90091','HH-90001','2026-09-10','HousingPlacement',4,NULL,NULL,'BG01','1 Test St','2026-10-01','TCT-X','Paint')");
CALL t_refused('3h', 'Repair request that also fills a placement date',
  "CALL sp_application_create('HA-2026-90091','HH-90001','2026-09-10','HomeRepair',4,NULL,NULL,'BG01',NULL,'2026-10-01','TCT-X','Paint')");
CALL t_refused('3i', 'Placement request missing its requested date',
  "CALL sp_application_create('HA-2026-90091','HH-90001','2026-09-10','HousingPlacement',4,NULL,NULL,'BG01','1 Test St',NULL,NULL,NULL)");
CALL t_refused('3j', 'Application dated in the future',
  "CALL sp_application_create('HA-2026-90091','HH-90001',CURDATE() + INTERVAL 1 DAY,'HomeRepair',4,NULL,NULL,'BG01',NULL,NULL,'TCT-X','Paint')");
CALL t_refused('3k', 'Application dated before the household registered',
  "CALL sp_application_create('HA-2026-90091','HH-90001','2026-08-01','HomeRepair',4,NULL,NULL,'BG01',NULL,NULL,'TCT-X','Paint')");
CALL t_refused('3l', 'Household registered in the future',
  "CALL sp_household_create('HH-90009','Ibang','Tao','9 Test St','BG01',2,NULL,NULL,NULL,CURDATE() + INTERVAL 1 DAY,TRUE)");


-- =====================================================================================
-- 4. Changed household sizes (application snapshots are not overwritten)
-- =====================================================================================
CALL t_works  ('4a', 'Household HH-90001 grows from 4 to 6 members',
  "CALL sp_household_update('HH-90001','Testerio','Juana','1 Test St','BG01',6,NULL,NULL,NULL,
                            'Testerio','Juana','1 Test St','BG01',4,NULL,NULL,NULL)");
CALL t_check  ('4b', 'Household now shows 6',
  (SELECT hhsize FROM households WHERE hh_no = 'HH-90001') = 6);
CALL t_check  ('4c', 'Its applications still keep the size 4 recorded when they were filed',
  (SELECT MIN(hhsize) = 4 AND MAX(hhsize) = 4 FROM applications WHERE hh_no = 'HH-90001'));


-- =====================================================================================
-- 5. Decisions
-- =====================================================================================
CALL t_works  ('5a', 'Approve HA-2026-90001',
  "CALL sp_application_decide('HA-2026-90001','APR','2026-09-20','SUB',NULL)");
CALL t_works  ('5b', 'Approve HA-2026-90002',
  "CALL sp_application_decide('HA-2026-90002','APR','2026-09-20','SUB',NULL)");
CALL t_works  ('5c', 'Approve HA-2026-90003',
  "CALL sp_application_decide('HA-2026-90003','APR','2026-09-20','SUB',NULL)");
CALL t_works  ('5d', 'Approve HA-2026-90004 (repair)',
  "CALL sp_application_decide('HA-2026-90004','APR','2026-09-20','SUB',NULL)");
CALL t_refused('5e', 'Decision dated before the application',
  "CALL sp_application_decide('HA-2026-90005','APR','2026-09-01','SUB',NULL)");
CALL t_refused('5f', 'Approval without a decision date',
  "CALL sp_application_decide('HA-2026-90005','APR',NULL,'SUB',NULL)");


-- =====================================================================================
-- 6. Housing units
-- =====================================================================================
CALL t_works  ('6a', 'Register HU-90001 (capacity 5)',
  "CALL sp_unit_create('HU-90001','PR01','Lot 1 Test Phase','ROW',40.50,5,'2026-09-01','AVL')");
CALL t_works  ('6b', 'Register HU-90002 (capacity 4)',
  "CALL sp_unit_create('HU-90002','PR01','Lot 2 Test Phase','APT',32.00,4,'2026-09-01','AVL')");
CALL t_works  ('6c', 'Register HU-90003 (capacity 2, too small for a family of 4)',
  "CALL sp_unit_create('HU-90003','PR01','Lot 3 Test Phase','DET',25.00,2,'2026-09-01','AVL')");
CALL t_works  ('6d', 'Register HU-90004 under Maintenance',
  "CALL sp_unit_create('HU-90004','PR01','Lot 4 Test Phase','DET',50.00,6,'2026-09-01','MNT')");
CALL t_works  ('6e', 'Register HU-90005 (will never be allocated)',
  "CALL sp_unit_create('HU-90005','PR01','Lot 5 Test Phase','APT',30.00,4,'2026-09-01','AVL')");
CALL t_refused('6f', 'Unit with floor area 0',
  "CALL sp_unit_create('HU-90009','PR01','Lot 9','APT',0,4,'2026-09-01','AVL')");
CALL t_refused('6g', 'Unit with capacity 0',
  "CALL sp_unit_create('HU-90009','PR01','Lot 9','APT',30,0,'2026-09-01','AVL')");
CALL t_refused('6h', 'New unit created as Occupied',
  "CALL sp_unit_create('HU-90009','PR01','Lot 9','APT',30,4,'2026-09-01','OCC')");
CALL t_refused('6i', 'Unit recorded in the future',
  "CALL sp_unit_create('HU-90009','PR01','Lot 9','APT',30,4,CURDATE() + INTERVAL 1 DAY,'AVL')");
CALL t_refused('6j', 'Unit in a project that does not exist',
  "CALL sp_unit_create('HU-90009','PR99','Lot 9','APT',30,4,'2026-09-01','AVL')");


-- =====================================================================================
-- 7. Unavailable units, insufficient capacity, ineligible requests
-- =====================================================================================
CALL t_refused('7a', 'Reserve a unit under Maintenance',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90001','HU-90004','2026-10-01',NULL)");
CALL t_refused('7b', 'Reserve a capacity-2 unit for a household of 4',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90001','HU-90003','2026-10-01',NULL)");
CALL t_refused('7c', 'Reserve for an application that is not approved',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90005','HU-90002','2026-10-01',NULL)");
CALL t_refused('7d', 'Reserve for a home repair application',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90004','HU-90002','2026-10-01',NULL)");
CALL t_refused('7e', 'Reservation dated before the approval',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90001','HU-90001','2026-09-15',NULL)");
CALL t_refused('7f', 'Reservation dated in the future',
  "CALL sp_alloc_reserve('AL-2026-90091','HA-2026-90001','HU-90001',CURDATE() + INTERVAL 5 DAY,NULL)");
CALL t_check  ('7g', 'None of the refused reservations left a row or changed a unit',
  (SELECT COUNT(*) FROM allocations WHERE alloc_no = 'AL-2026-90091') = 0
  AND (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90004') = 'MNT'
  AND (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90002') = 'AVL');


-- =====================================================================================
-- 8. Competing reservations and current unit-state synchronization
--    (The real two-user test is in the manual steps at the bottom.)
-- =====================================================================================
CALL t_works  ('8a', 'Reserve HU-90001 for HA-2026-90001',
  "CALL sp_alloc_reserve('AL-2026-90001','HA-2026-90001','HU-90001','2026-10-01','Test reservation')");
CALL t_check  ('8b', 'HU-90001 is now Reserved',
  (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90001') = 'RSV');
CALL t_refused('8c', 'A second request tries to reserve the same unit',
  "CALL sp_alloc_reserve('AL-2026-90092','HA-2026-90002','HU-90001','2026-10-02',NULL)");
CALL t_refused('8d', 'The same request tries to hold a second unit',
  "CALL sp_alloc_reserve('AL-2026-90093','HA-2026-90001','HU-90002','2026-10-03',NULL)");
CALL t_check  ('8e', 'HU-90001 has exactly one active allocation',
  (SELECT COUNT(*) FROM allocations WHERE unit_no = 'HU-90001' AND statcode IN ('RSV','OCC')) = 1);
CALL t_refused('8f', 'Staff try to set a reserved unit to Maintenance',
  "CALL sp_unit_update('HU-90001','PR01','Lot 1 Test Phase','ROW',40.50,5,'2026-09-01','MNT',
                       'PR01','Lot 1 Test Phase','ROW',40.50,5,'2026-09-01','RSV')");
CALL t_refused('8g', 'Staff try to mark a free unit Occupied by hand',
  "CALL sp_unit_update('HU-90005','PR01','Lot 5 Test Phase','APT',30.00,4,'2026-09-01','OCC',
                       'PR01','Lot 5 Test Phase','APT',30.00,4,'2026-09-01','AVL')");
CALL t_refused('8h', 'Lower capacity below the reserved household size',
  "CALL sp_unit_update('HU-90001','PR01','Lot 1 Test Phase','ROW',40.50,3,'2026-09-01','RSV',
                       'PR01','Lot 1 Test Phase','ROW',40.50,5,'2026-09-01','RSV')");


-- =====================================================================================
-- 9. Genuine ended occupancy
-- =====================================================================================
CALL t_works  ('9a', 'Household moves in',
  "CALL sp_alloc_movein('AL-2026-90001','2026-10-05',NULL)");
CALL t_check  ('9b', 'Allocation and unit both show Occupied',
  (SELECT statcode FROM allocations WHERE alloc_no = 'AL-2026-90001') = 'OCC'
  AND (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90001') = 'OCC');
CALL t_works  ('9c', 'Household moves out',
  "CALL sp_alloc_end('AL-2026-90001','2026-11-01','Moved out')");
CALL t_check  ('9d', 'Ended allocation keeps its real move-in and end dates; unit is Available again',
  (SELECT statcode = 'END' AND moveindt = '2026-10-05' AND enddate = '2026-11-01'
     FROM allocations WHERE alloc_no = 'AL-2026-90001')
  AND (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90001') = 'AVL');
CALL t_refused('9e', 'Editing the dates of an ended occupancy',
  "CALL sp_alloc_correct('AL-2026-90001','2026-10-01','2026-10-05','2026-10-02','2026-10-05',NULL)");
CALL t_refused('9f', 'Ending an allocation that is already ended',
  "CALL sp_alloc_end('AL-2026-90001','2026-11-02',NULL)");


-- =====================================================================================
-- 10. Sequential allocations (history is kept, unit is reused)
-- =====================================================================================
CALL t_works  ('10a', 'Next household reserves the same unit after the move-out',
  "CALL sp_alloc_reserve('AL-2026-90002','HA-2026-90002','HU-90001','2026-11-05',NULL)");
CALL t_check  ('10b', 'HU-90001 has two allocations: one Ended, one Reserved',
  (SELECT COUNT(*) FROM allocations WHERE unit_no = 'HU-90001') = 2
  AND (SELECT COUNT(*) FROM allocations WHERE unit_no = 'HU-90001' AND statcode = 'END') = 1
  AND (SELECT COUNT(*) FROM allocations WHERE unit_no = 'HU-90001' AND statcode = 'RSV') = 1);
CALL t_refused('10c', 'A unit with allocation history cannot be deleted',
  "CALL sp_unit_delete('HU-90001')");


-- =====================================================================================
-- 11. Canceled reservation without move-in
-- =====================================================================================
CALL t_works  ('11a', 'Reserve HU-90002 for HA-2026-90003',
  "CALL sp_alloc_reserve('AL-2026-90003','HA-2026-90003','HU-90002','2026-10-10',NULL)");
CALL t_works  ('11b', 'Cancel the reservation',
  "CALL sp_alloc_cancel('AL-2026-90003','2026-10-20','Household declined')");
CALL t_check  ('11c', 'Canceled record kept with no move-in date; unit Available again',
  (SELECT statcode = 'CAN' AND moveindt IS NULL AND enddate = '2026-10-20'
     FROM allocations WHERE alloc_no = 'AL-2026-90003')
  AND (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90002') = 'AVL');
CALL t_refused('11d', 'Moving in on a canceled reservation',
  "CALL sp_alloc_movein('AL-2026-90003','2026-10-25',NULL)");
CALL t_refused('11e', 'Deleting an allocation without confirming it was an error',
  "CALL sp_alloc_delete_erroneous('AL-2026-90003',FALSE)");
CALL t_works  ('11f', 'An allocation typed in by mistake is reserved...',
  "CALL sp_alloc_reserve('AL-2026-90004','HA-2026-90003','HU-90002','2026-11-10',NULL)");
CALL t_works  ('11g', '...and deleted as erroneous',
  "CALL sp_alloc_delete_erroneous('AL-2026-90004',TRUE)");
CALL t_check  ('11h', 'Deleting the erroneous allocation made the unit Available again',
  (SELECT statcode FROM housingunits WHERE unit_no = 'HU-90002') = 'AVL'
  AND (SELECT COUNT(*) FROM allocations WHERE alloc_no = 'AL-2026-90004') = 0);


-- =====================================================================================
-- 12. Cash and goods applicability
-- =====================================================================================
CALL t_works  ('12a', 'Cash release',
  "CALL sp_release_create_cash('RL-2026-900001','HA-2026-90004','2026-10-01','HSP',5000.00,'CSH','OR-T-1001','First tranche')");
CALL t_works  ('12b', 'In-kind release: roofing sheets',
  "CALL sp_release_create_inkind('RL-2026-900003','HA-2026-90004','2026-10-02','HSP','IT01',10,NULL)");
CALL t_check  ('12c', 'Goods release has item details and no cash row (not a 0-peso value)',
  (SELECT COUNT(*) FROM inkindreleases WHERE rel_no = 'RL-2026-900003') = 1
  AND (SELECT COUNT(*) FROM cashreleases WHERE rel_no = 'RL-2026-900003') = 0);
CALL t_check  ('12d', 'Cash release has cash details and no item row',
  (SELECT COUNT(*) FROM cashreleases WHERE rel_no = 'RL-2026-900001') = 1
  AND (SELECT COUNT(*) FROM inkindreleases WHERE rel_no = 'RL-2026-900001') = 0);
CALL t_refused('12e', 'Adding cash details to a goods release',
  "INSERT INTO cashreleases (rel_no, amount, modecode, payref) VALUES ('RL-2026-900003', 100, 'CSH', 'X')");
CALL t_refused('12f', 'Cash release of 0 pesos',
  "CALL sp_release_create_cash('RL-2026-900091','HA-2026-90004','2026-10-01','HSP',0,'CSH','OR-X',NULL)");
CALL t_refused('12g', 'Cash release with a blank payment reference',
  "CALL sp_release_create_cash('RL-2026-900091','HA-2026-90004','2026-10-01','HSP',100,'CSH','  ',NULL)");
CALL t_refused('12h', 'Goods release with quantity 0',
  "CALL sp_release_create_inkind('RL-2026-900091','HA-2026-90004','2026-10-02','HSP','IT01',0,NULL)");
CALL t_refused('12i', 'Goods release with an item not in the catalog',
  "CALL sp_release_create_inkind('RL-2026-900091','HA-2026-90004','2026-10-02','HSP','IT99',1,NULL)");
CALL t_refused('12j', 'Release for an application that is not approved',
  "CALL sp_release_create_cash('RL-2026-900091','HA-2026-90005','2026-10-01','HSP',100,'CSH','OR-X',NULL)");
CALL t_refused('12k', 'Release dated before the approval',
  "CALL sp_release_create_cash('RL-2026-900091','HA-2026-90004','2026-09-15','HSP',100,'CSH','OR-X',NULL)");
CALL t_refused('12l', 'Release dated in the future',
  "CALL sp_release_create_cash('RL-2026-900091','HA-2026-90004',CURDATE() + INTERVAL 1 DAY,'HSP',100,'CSH','OR-X',NULL)");
CALL t_check  ('12m', 'None of the refused releases left a partial row',
  (SELECT COUNT(*) FROM releases WHERE rel_no = 'RL-2026-900091') = 0);


-- =====================================================================================
-- 13. Equal release amounts (two real releases are not merged)
-- =====================================================================================
CALL t_works  ('13a', 'Second cash release with the same amount and same reference',
  "CALL sp_release_create_cash('RL-2026-900002','HA-2026-90004','2026-10-15','HSP',5000.00,'CSH','OR-T-1001','Second tranche')");
CALL t_check  ('13b', 'Both are kept: 2 records totalling 10,000',
  (SELECT COUNT(*) = 2 AND SUM(c.amount) = 10000
     FROM releases r JOIN cashreleases c ON c.rel_no = r.rel_no
    WHERE r.app_no = 'HA-2026-90004'));


-- =====================================================================================
-- 14. Mixed measures (sheets and bags are never added together)
-- =====================================================================================
CALL t_works  ('14a', 'In-kind release: cement bags for the same application',
  "CALL sp_release_create_inkind('RL-2026-900004','HA-2026-90004','2026-10-03','HSP','IT03',5,NULL)");
CALL t_check  ('14b', 'Two goods rows, each with its own item and measure',
  (SELECT COUNT(*) = 2 AND COUNT(DISTINCT i.measure) = 2
     FROM releases r JOIN inkindreleases k ON k.rel_no = r.rel_no
     JOIN items i ON i.itemcode = k.itemcode
    WHERE r.app_no = 'HA-2026-90004'));


-- =====================================================================================
-- 15. Stale saves (someone else changed the record after it was opened)
-- =====================================================================================
CALL t_refused('15a', 'Household saved with old values that are out of date (size was 4, now 6)',
  "CALL sp_household_update('HH-90001','Testerio','Juana','1 Test St','BG01',5,NULL,NULL,NULL,
                            'Testerio','Juana','1 Test St','BG01',4,NULL,NULL,NULL)");
CALL t_refused('15b', 'Unit saved with an out-of-date state',
  "CALL sp_unit_update('HU-90002','PR01','Lot 2 Test Phase','APT',33.00,4,'2026-09-01','AVL',
                       'PR01','Lot 2 Test Phase','APT',32.00,4,'2026-09-01','RSV')");
CALL t_refused('15c', 'Decision made from an out-of-date state (it is Submitted, not Under Review)',
  "CALL sp_application_decide('HA-2026-90005','REJ','2026-09-20','URV',NULL)");
CALL t_refused('15d', 'Cash release corrected from an out-of-date amount',
  "CALL sp_release_correct('RL-2026-900001','2026-10-01','HSP','First tranche',4500,'CSH','OR-T-1001',NULL,
                           '2026-10-01','HSP','First tranche',4000,'CSH','OR-T-1001',NULL)");
CALL t_works  ('15e', 'The same correction from the current values works',
  "CALL sp_release_correct('RL-2026-900001','2026-10-01','HSP','First tranche (corrected)',5000,'CSH','OR-T-1001',NULL,
                           '2026-10-01','HSP','First tranche',5000,'CSH','OR-T-1001',NULL)");
CALL t_refused('15f', 'Shared label renamed from an out-of-date name',
  "CALL sp_barangay_rename('BG01','Not The Current Name','Anything')");
CALL t_works  ('15h', 'Saving a unit with no changes is not mistaken for a stale save',
  "CALL sp_unit_update('HU-90002','PR01','Lot 2 Test Phase','APT',32.00,4,'2026-09-01','AVL',
                       'PR01','Lot 2 Test Phase','APT',32.00,4,'2026-09-01','AVL')");
CALL t_check  ('15g', 'The refused saves changed nothing',
  (SELECT hhsize FROM households WHERE hh_no = 'HH-90001') = 6
  AND (SELECT floorar FROM housingunits WHERE unit_no = 'HU-90002') = 32.00);


-- =====================================================================================
-- 16. Protected deletion and protected history
-- =====================================================================================
CALL t_refused('16a', 'Delete a household that has applications',
  "CALL sp_household_delete('HH-90001',TRUE)");
CALL t_refused('16b', 'Delete an application that has releases',
  "CALL sp_application_delete('HA-2026-90004',TRUE)");
CALL t_refused('16c', 'Delete an application that has allocations',
  "CALL sp_application_delete('HA-2026-90001',TRUE)");
CALL t_refused('16d', 'Change the decision of an application that has releases',
  "CALL sp_application_decide('HA-2026-90004','REJ','2026-09-21','APR','2026-09-20')");
CALL t_refused('16e', 'Delete a release without confirming it was an error',
  "CALL sp_release_delete_erroneous('RL-2026-900002',FALSE)");
CALL t_works  ('16f', 'Delete a household registered by mistake (no applications)',
  "CALL sp_household_create('HH-90008','Mali','Entry','8 Test St','BG03',1,NULL,NULL,NULL,'2026-09-01',TRUE)");
CALL t_works  ('16g', '...confirmed as erroneous',
  "CALL sp_household_delete('HH-90008',TRUE)");
CALL t_works  ('16h', 'Delete an unused unit registered by mistake',
  "CALL sp_unit_create('HU-90008','PR01','Lot 8 Test Phase','APT',30,4,'2026-09-01','AVL')");
CALL t_works  ('16i', '...with no allocations, so deletion is allowed',
  "CALL sp_unit_delete('HU-90008')");


-- =====================================================================================
-- 17. Report inputs and period endpoints
-- =====================================================================================
CALL t_refused('17a', 'Report 1: first date after the last date',
  "CALL sp_report1_household_participation('2026-12-01','2026-01-01',NULL,NULL,NULL,NULL,0)");
CALL t_refused('17b', 'Report 1: negative minimum count',
  "CALL sp_report1_household_participation('2026-01-01','2026-12-01',NULL,NULL,NULL,NULL,-1)");
CALL t_refused('17c', 'Report 2: first date after the last date',
  "CALL sp_report2_unit_allocation_activity('2026-12-01','2026-01-01',NULL,NULL,NULL,NULL,0)");
CALL t_refused('17d', 'Report 2: negative minimum count',
  "CALL sp_report2_unit_allocation_activity('2026-01-01','2026-12-01',NULL,NULL,NULL,NULL,-1)");
CALL t_refused('17e', 'Report 3: missing date',
  "CALL sp_report3_applications_by_locality(NULL,'2026-12-01',NULL,NULL,NULL,0)");
CALL t_refused('17f', 'Report 4: negative peso minimum',
  "CALL sp_report4_cash_releases('2026-01-01','2026-12-01',NULL,NULL,NULL,NULL,-1)");


-- =====================================================================================
-- RESULTS
-- =====================================================================================
SELECT test_no, scenario, expected, result, message
  FROM test_results ORDER BY id;

SELECT COUNT(*)                    AS tests_run,
       SUM(result = 'PASS')        AS passed,
       SUM(result = 'FAIL')        AS failed,
       IF(SUM(result = 'FAIL') = 0, 'ALL TESTS PASSED', 'SOME TESTS FAILED - see the list') AS summary
  FROM test_results;


-- =====================================================================================
-- REPORT CHECKS TO SHOW ON SCREEN (period endpoints and rows with no activity)
-- Each call opens result tabs; the comment says what the grid should show.
-- =====================================================================================

-- Report 2, period starting exactly on 2026-10-01 (AL-2026-90001's date):
-- HU-90001 shows allocation_count = 1, because the start date is inclusive.
CALL sp_report2_unit_allocation_activity('2026-10-01','2026-10-01','HU-90001',NULL,NULL,NULL,0);

-- Report 2, period ending exactly on 2026-11-05 (AL-2026-90002's date):
-- HU-90001 shows allocation_count = 1 (only the 2026-11-05 one), because the end date is inclusive.
CALL sp_report2_unit_allocation_activity('2026-10-02','2026-11-05','HU-90001',NULL,NULL,NULL,0);

-- Report 2 for a unit with no allocations: HU-90005 is still listed, with allocation_count = 0.
CALL sp_report2_unit_allocation_activity('2026-01-01','2026-11-30','HU-90005',NULL,NULL,NULL,0);

-- Report 1 for a household with no applications: HH-90003 is still listed, with application_count = 0.
CALL sp_report1_household_participation('2026-01-01','2026-11-30','HH-90003',NULL,NULL,NULL,0);


-- =====================================================================================
-- Clean up: remove the test records and helpers
-- =====================================================================================
CALL t_cleanup();
DROP PROCEDURE IF EXISTS t_works;
DROP PROCEDURE IF EXISTS t_refused;
DROP PROCEDURE IF EXISTS t_check;
DROP PROCEDURE IF EXISTS t_cleanup;
SET SQL_SAFE_UPDATES = @g12_old_safe;


-- =====================================================================================
-- MANUAL TESTS (need two connections or a different login)
-- =====================================================================================
--
-- A. Simultaneous reservations (two users at the same moment)
--    Use any Available unit and two approved placement applications that fit it.
--    Open two query tabs in Workbench (or two computers).
--      Tab 1:  START TRANSACTION;
--              UPDATE housingunits SET statcode = 'RSV' WHERE unit_no = 'HU-xxxxx' AND statcode = 'AVL';
--              -- 1 row affected; do not commit yet
--      Tab 2:  CALL sp_alloc_reserve('AL-2026-xxxxx', '<second application>', 'HU-xxxxx', CURDATE(), NULL);
--              -- waits, because Tab 1 holds the row
--      Tab 1:  COMMIT;
--      Tab 2:  now fails with "The unit is no longer Available", and its allocation row is rolled back.
--    In the app: two people pick the same unit in Reserve; whoever saves second gets that message.
--
-- B. Authorized access (log in as each account)
--      As staff / Staff#2026:           CALL sp_unit_delete('HU-xxxxx');
--                                       -> refused: execute command denied (staff cannot delete)
--      As supervisor / Super#2026:      CALL sp_unit_delete('HU-xxxxx');
--                                       -> allowed, but still refused if the unit has allocations
--    In the app the staff account sees "Only a supervisor can delete records."
-- =====================================================================================
