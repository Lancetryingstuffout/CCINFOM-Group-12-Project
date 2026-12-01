--  GROUP 12  -  Housing and Amelioration Program Management
--  Database creation script for G12_houseaid



CREATE DATABASE IF NOT EXISTS G12_houseaid;
USE G12_houseaid;


CREATE TABLE appstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_appstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE unittypes (
  typecode VARCHAR(3)   PRIMARY KEY,
  typename VARCHAR(20)  NOT NULL UNIQUE,
  typedesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_unittypes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE unitstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_unitstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE allocstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_allocstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE purposes (
  purpcode VARCHAR(3)   PRIMARY KEY,
  purpname VARCHAR(20)  NOT NULL UNIQUE,
  purpdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_purposes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE paymodes (
  modecode VARCHAR(3)   PRIMARY KEY,
  modename VARCHAR(20)  NOT NULL UNIQUE,
  modedesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_paymodes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE barangays (
  brgycode VARCHAR(12)  PRIMARY KEY,
  brgyname VARCHAR(100) NOT NULL,
  CONSTRAINT ck_barangays_text CHECK (TRIM(brgycode) <> '' AND TRIM(brgyname) <> '')
) ENGINE=InnoDB;

CREATE TABLE projects (
  projcode VARCHAR(12)  PRIMARY KEY,
  projname VARCHAR(100) NOT NULL,
  CONSTRAINT ck_projects_text CHECK (TRIM(projcode) <> '' AND TRIM(projname) <> '')
) ENGINE=InnoDB;

CREATE TABLE items (
  itemcode VARCHAR(16)  PRIMARY KEY,
  itemname VARCHAR(120) NOT NULL,
  measure  VARCHAR(24)  NOT NULL,
  CONSTRAINT ck_items_text CHECK (TRIM(itemcode) <> '' AND TRIM(itemname) <> '' AND TRIM(measure) <> '')
) ENGINE=InnoDB;

-- FOR MEMBER 1
CREATE TABLE households (
  hh_no    VARCHAR(16)   PRIMARY KEY,
  rep_last VARCHAR(80)   NOT NULL,
  rep_frst VARCHAR(100)  NOT NULL,
  address  VARCHAR(200)  NOT NULL,
  brgycode VARCHAR(12)   NOT NULL,
  hhsize   SMALLINT      NOT NULL,
  income   DECIMAL(12,2),
  incdate  DATE,
  phone    VARCHAR(30),
  regdate  DATE          NOT NULL,
  CONSTRAINT fk_barangay_household FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT ck_households_text   CHECK (TRIM(hh_no) <> '' AND TRIM(rep_last) <> '' AND TRIM(rep_frst) <> '' AND TRIM(address) <> ''),
  CONSTRAINT ck_households_size   CHECK (hhsize > 0),
  -- known income (0 allowed) needs its date; unknown income has none
  CONSTRAINT ck_households_income CHECK ((income IS NULL AND incdate IS NULL) OR (income >= 0 AND incdate IS NOT NULL))
) ENGINE=InnoDB;

-- FOR MEMBER 3
CREATE TABLE applications (
  app_no   VARCHAR(20)   PRIMARY KEY,
  hh_no    VARCHAR(16)   NOT NULL,
  appdate  DATE          NOT NULL,
  aidtype  ENUM('HousingPlacement','HomeRepair') NOT NULL,
  statcode VARCHAR(3)    NOT NULL DEFAULT 'SUB',
  decdate  DATE,
  hhsize   SMALLINT      NOT NULL,          -- application-time snapshot
  income   DECIMAL(12,2),                   -- application-time snapshot
  incdate  DATE,
  brgycode VARCHAR(12)   NOT NULL,          -- application-time locality
  CONSTRAINT fk_household_application FOREIGN KEY (hh_no)    REFERENCES households(hh_no),
  CONSTRAINT fk_appstat_application   FOREIGN KEY (statcode) REFERENCES appstats(statcode),
  CONSTRAINT fk_barangay_application  FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT ck_applications_text     CHECK (TRIM(app_no) <> ''),
  CONSTRAINT ck_applications_size     CHECK (hhsize > 0),
  CONSTRAINT ck_applications_income   CHECK ((income IS NULL AND incdate IS NULL) OR (income >= 0 AND incdate IS NOT NULL)),
  -- Approved/Rejected need a decision date no earlier than the application
  CONSTRAINT ck_applications_decision CHECK (
       (statcode IN ('APR','REJ') AND decdate IS NOT NULL AND decdate >= appdate)
    OR (statcode NOT IN ('APR','REJ') AND decdate IS NULL))
) ENGINE=InnoDB;

CREATE TABLE placementapps (
  app_no   VARCHAR(20)  PRIMARY KEY,
  fromaddr VARCHAR(200) NOT NULL,
  needby   DATE         NOT NULL,   
  CONSTRAINT fk_application_placementapp FOREIGN KEY (app_no) REFERENCES applications(app_no),
  CONSTRAINT ck_placementapps_text CHECK (TRIM(fromaddr) <> '')
) ENGINE=InnoDB;

CREATE TABLE repairapps (
  app_no   VARCHAR(20)  PRIMARY KEY,
  propref  VARCHAR(60)  NOT NULL,
  workdesc VARCHAR(500) NOT NULL,
  CONSTRAINT fk_application_repairapp FOREIGN KEY (app_no) REFERENCES applications(app_no),
  CONSTRAINT ck_repairapps_text CHECK (TRIM(propref) <> '' AND TRIM(workdesc) <> '')
) ENGINE=InnoDB;

-- FOR MEMBER 2
CREATE TABLE housingunits (
  unit_no  VARCHAR(20)  PRIMARY KEY,
  projcode VARCHAR(12)  NOT NULL,
  address  VARCHAR(200) NOT NULL,
  brgycode VARCHAR(12)  NOT NULL,
  typecode VARCHAR(3)   NOT NULL,
  floorar  DECIMAL(7,2) NOT NULL,
  capacity SMALLINT     NOT NULL,
  statcode VARCHAR(3)   NOT NULL DEFAULT 'AVL',
  recdate  DATE         NOT NULL,
  CONSTRAINT fk_project_unit   FOREIGN KEY (projcode) REFERENCES projects(projcode),
  CONSTRAINT fk_barangay_unit  FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT fk_unittype_unit  FOREIGN KEY (typecode) REFERENCES unittypes(typecode),
  CONSTRAINT fk_unitstat_unit  FOREIGN KEY (statcode) REFERENCES unitstats(statcode),
  CONSTRAINT ck_housingunits_text     CHECK (TRIM(unit_no) <> '' AND TRIM(address) <> ''),
  CONSTRAINT ck_housingunits_floorar  CHECK (floorar  > 0),
  CONSTRAINT ck_housingunits_capacity CHECK (capacity > 0)
) ENGINE=InnoDB;

CREATE TABLE allocations (
  alloc_no VARCHAR(20)  PRIMARY KEY,
  app_no   VARCHAR(20)  NOT NULL,   
  unit_no  VARCHAR(20)  NOT NULL,
  allocdt  DATE         NOT NULL,
  statcode VARCHAR(3)   NOT NULL,
  moveindt DATE,
  enddate  DATE,
  remarks  VARCHAR(500),
  CONSTRAINT fk_placementapp_allocation FOREIGN KEY (app_no)   REFERENCES placementapps(app_no),
  CONSTRAINT fk_unit_allocation         FOREIGN KEY (unit_no)  REFERENCES housingunits(unit_no),
  CONSTRAINT fk_allocstat_allocation    FOREIGN KEY (statcode) REFERENCES allocstats(statcode),
  CONSTRAINT ck_allocations_text CHECK (TRIM(alloc_no) <> ''),
  -- move-in present exactly for Occupied/Ended, never before allocation
  CONSTRAINT ck_allocations_movein CHECK (
       (statcode IN ('OCC','END') AND moveindt IS NOT NULL AND moveindt >= allocdt)
    OR (statcode IN ('RSV','CAN') AND moveindt IS NULL)),
  -- end date absent while active; >= move-in when Ended; >= allocation when Canceled
  CONSTRAINT ck_allocations_end CHECK (
       (statcode IN ('RSV','OCC') AND enddate IS NULL)
    OR (statcode = 'END' AND enddate IS NOT NULL AND enddate >= moveindt)
    OR (statcode = 'CAN' AND enddate IS NOT NULL AND enddate >= allocdt))
) ENGINE=InnoDB;

-- FOR MEMBER 4
CREATE TABLE releases (
  rel_no   VARCHAR(24)  PRIMARY KEY,
  app_no   VARCHAR(20)  NOT NULL,
  reldate  DATE         NOT NULL,
  purpcode VARCHAR(3)   NOT NULL,
  reltype  ENUM('Cash','InKind') NOT NULL,
  remarks  VARCHAR(500),
  CONSTRAINT fk_application_release FOREIGN KEY (app_no)   REFERENCES applications(app_no),
  CONSTRAINT fk_purpose_release     FOREIGN KEY (purpcode) REFERENCES purposes(purpcode),
  CONSTRAINT ck_releases_text CHECK (TRIM(rel_no) <> '')
) ENGINE=InnoDB;

CREATE TABLE cashreleases (
  rel_no   VARCHAR(24)   PRIMARY KEY,
  amount   DECIMAL(12,2) NOT NULL,
  modecode VARCHAR(3)    NOT NULL,
  payref   VARCHAR(60)   NOT NULL,   -- not unique across releases
  CONSTRAINT fk_release_cashrelease FOREIGN KEY (rel_no)   REFERENCES releases(rel_no),
  CONSTRAINT fk_paymode_cashrelease FOREIGN KEY (modecode) REFERENCES paymodes(modecode),
  CONSTRAINT ck_cashreleases_amount CHECK (amount > 0),
  CONSTRAINT ck_cashreleases_payref CHECK (TRIM(payref) <> '')
) ENGINE=InnoDB;

CREATE TABLE inkindreleases (
  rel_no   VARCHAR(24)   PRIMARY KEY,
  itemcode VARCHAR(16)   NOT NULL,
  qty      DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_release_inkindrelease FOREIGN KEY (rel_no)   REFERENCES releases(rel_no),
  CONSTRAINT fk_item_inkindrelease    FOREIGN KEY (itemcode) REFERENCES items(itemcode),
  CONSTRAINT ck_inkindreleases_qty CHECK (qty > 0)
) ENGINE=InnoDB;


CREATE INDEX ix_households_name    ON households(rep_last, rep_frst, hh_no);
CREATE INDEX ix_applications_date  ON applications(appdate, app_no);
CREATE INDEX ix_allocations_unit   ON allocations(unit_no, allocdt);
CREATE INDEX ix_allocations_newest ON allocations(allocdt, alloc_no);
CREATE INDEX ix_releases_newest    ON releases(reldate, rel_no);


START TRANSACTION;
INSERT INTO appstats (statcode,statname,statdesc,active) VALUES
 ('SUB','Submitted',  'description here', 1),
 ('URV','UnderReview','description here', 1),
 ('APR','Approved',   'description here', 1),
 ('REJ','Rejected',   'description here', 1),
 ('WDR','Withdrawn',  'description here', 1);

INSERT INTO unittypes (typecode,typename,typedesc,active) VALUES
 ('DET','Detached', 'description here', 1),
 ('ROW','Rowhouse', 'description here', 1),
 ('APT','Apartment','description here', 1);

INSERT INTO unitstats (statcode,statname,statdesc,active) VALUES
 ('AVL','Available',  'description here', 1),
 ('RSV','Reserved',   'description here', 1),
 ('OCC','Occupied',   'description here', 1),
 ('MNT','Maintenance','description here', 1),
 ('RET','Retired',    'description here', 1);

INSERT INTO allocstats (statcode,statname,statdesc,active) VALUES
 ('RSV','Reserved','description here', 1),
 ('OCC','Occupied','description here', 1),
 ('END','Ended',   'description here', 1),
 ('CAN','Canceled','description here', 1);

INSERT INTO purposes (purpcode,purpname,purpdesc,active) VALUES
 ('HSP','HousingSupport','description here', 1),
 ('SUP','Supplementary', 'description here', 1);

INSERT INTO paymodes (modecode,modename,modedesc,active) VALUES
 ('CSH','Cash',        'description here', 1),
 ('BNK','BankTransfer','description here', 1),
 ('CHK','Check',       'description here', 1);
COMMIT;

DELIMITER $$

-- SHARED TRIGGERS
-- other members can use these

CREATE TRIGGER trg_households_bi BEFORE INSERT ON households FOR EACH ROW
BEGIN
  IF NEW.regdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration and income dates cannot be in the future.';
  END IF;
END$$

CREATE TRIGGER trg_households_bu BEFORE UPDATE ON households FOR EACH ROW
BEGIN
  IF NEW.hh_no <> OLD.hh_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The household reference cannot be changed.';
  END IF;
  IF NEW.regdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration and income dates cannot be in the future.';
  END IF;
  IF NEW.regdate > OLD.regdate AND EXISTS (SELECT 1 FROM applications a
        WHERE a.hh_no = NEW.hh_no AND a.appdate < NEW.regdate) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration date would be after one of this household''s applications.';
  END IF;
END$$

CREATE TRIGGER trg_applications_bi BEFORE INSERT ON applications FOR EACH ROW
BEGIN
  DECLARE v_reg DATE;
  SELECT regdate INTO v_reg FROM households WHERE hh_no = NEW.hh_no;
  IF NEW.statcode <> 'SUB' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new application must start as Submitted.';
  END IF;
  IF NEW.appdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application and income dates cannot be in the future.';
  END IF;
  IF NEW.appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot precede household registration.';
  END IF;
END$$

CREATE TRIGGER trg_applications_bu BEFORE UPDATE ON applications FOR EACH ROW
BEGIN
  DECLARE v_reg DATE;
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
  IF NEW.appdate > CURDATE() OR NEW.decdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application, decision and income dates cannot be in the future.';
  END IF;
  SELECT regdate INTO v_reg FROM households WHERE hh_no = NEW.hh_no;
  IF NEW.appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot precede household registration.';
  END IF;
  -- stream details must exist before approval
  IF NEW.statcode = 'APR' AND OLD.statcode <> 'APR' AND NOT (
       (NEW.aidtype = 'HousingPlacement' AND EXISTS (SELECT 1 FROM placementapps p WHERE p.app_no = NEW.app_no))
    OR (NEW.aidtype = 'HomeRepair'       AND EXISTS (SELECT 1 FROM repairapps   r WHERE r.app_no = NEW.app_no))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement or repair details must be complete before approval.';
  END IF;
  IF NEW.aidtype <> OLD.aidtype AND (
       EXISTS (SELECT 1 FROM placementapps p WHERE p.app_no = NEW.app_no)
    OR EXISTS (SELECT 1 FROM repairapps   r WHERE r.app_no = NEW.app_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Remove the stream details before changing the assistance stream.';
  END IF;
  -- once a unit or a release depends on the approval, keep it intact
  IF (EXISTS (SELECT 1 FROM allocations al WHERE al.app_no = OLD.app_no)
      OR EXISTS (SELECT 1 FROM releases rl WHERE rl.app_no = OLD.app_no))
     AND (NEW.hh_no <> OLD.hh_no OR NEW.statcode <> 'APR' OR NEW.decdate <> OLD.decdate
          OR NEW.hhsize <> OLD.hhsize OR NEW.appdate <> OLD.appdate) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application has allocations or releases; its household, dates, decision and size cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_placementapps_bi BEFORE INSERT ON placementapps FOR EACH ROW
BEGIN
  IF (SELECT aidtype FROM applications WHERE app_no = NEW.app_no) <> 'HousingPlacement' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement details are only for HousingPlacement applications.';
  END IF;
END$$

CREATE TRIGGER trg_placementapps_bu BEFORE UPDATE ON placementapps FOR EACH ROW
BEGIN
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_repairapps_bi BEFORE INSERT ON repairapps FOR EACH ROW
BEGIN
  IF (SELECT aidtype FROM applications WHERE app_no = NEW.app_no) <> 'HomeRepair' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Repair details are only for HomeRepair applications.';
  END IF;
END$$

CREATE TRIGGER trg_repairapps_bu BEFORE UPDATE ON repairapps FOR EACH ROW
BEGIN
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_releases_bi BEFORE INSERT ON releases FOR EACH ROW
BEGIN
  DECLARE v_stat VARCHAR(3); DECLARE v_dec DATE;
  SELECT statcode, decdate INTO v_stat, v_dec FROM applications WHERE app_no = NEW.app_no;
  IF v_stat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Releases can only be recorded for an approved application.';
  END IF;
  IF NEW.reldate < v_dec OR NEW.reldate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release date must be on or after the decision and not in the future.';
  END IF;
END$$

CREATE TRIGGER trg_releases_bu BEFORE UPDATE ON releases FOR EACH ROW
BEGIN
  DECLARE v_dec DATE;
  IF NEW.rel_no <> OLD.rel_no OR NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Release reference and application attribution cannot be changed.';
  END IF;
  IF NEW.reltype <> OLD.reltype THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cash and in-kind form cannot be switched on a saved release.';
  END IF;
  SELECT decdate INTO v_dec FROM applications WHERE app_no = NEW.app_no;
  IF NEW.reldate < v_dec OR NEW.reldate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release date must be on or after the decision and not in the future.';
  END IF;
END$$

CREATE TRIGGER trg_cashreleases_bi BEFORE INSERT ON cashreleases FOR EACH ROW
BEGIN
  IF (SELECT reltype FROM releases WHERE rel_no = NEW.rel_no) <> 'Cash' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cash details are only for Cash releases.';
  END IF;
END$$

CREATE TRIGGER trg_inkindreleases_bi BEFORE INSERT ON inkindreleases FOR EACH ROW
BEGIN
  IF (SELECT reltype FROM releases WHERE rel_no = NEW.rel_no) <> 'InKind' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Item details are only for InKind releases.';
  END IF;
END$$

-- MEMBER 2 TRIGGERS ------------------------------------------------------

CREATE TRIGGER trg_housingunits_bi BEFORE INSERT ON housingunits FOR EACH ROW
BEGIN
  IF NEW.recdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be in the future.';
  END IF;
  IF NEW.statcode NOT IN ('AVL','MNT') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new unit must start as Available or Maintenance.';
  END IF;
END$$

CREATE TRIGGER trg_housingunits_bu BEFORE UPDATE ON housingunits FOR EACH ROW
BEGIN
  DECLARE v_active VARCHAR(3) DEFAULT NULL;   -- state of the unit's active allocation, if any
  DECLARE v_size   SMALLINT   DEFAULT NULL;   -- household size on that allocation's application
  DECLARE v_first  DATE       DEFAULT NULL;   -- unit's first allocation date

  IF NEW.unit_no <> OLD.unit_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit reference cannot be changed.';
  END IF;
  IF NEW.recdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be in the future.';
  END IF;

  SELECT al.statcode, ap.hhsize INTO v_active, v_size
    FROM allocations al
    JOIN applications ap ON ap.app_no = al.app_no
   WHERE al.unit_no = NEW.unit_no AND al.statcode IN ('RSV','OCC')
   LIMIT 1;

  -- unit state must match its active allocation
  IF v_active IS NOT NULL AND NEW.statcode <> v_active THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit has an active reservation or occupancy; end or cancel it before changing the unit state.';
  END IF;
  IF v_active IS NULL AND NEW.statcode IN ('RSV','OCC') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved and Occupied are set only through the allocation procedures.';
  END IF;
  IF v_size IS NOT NULL AND NEW.capacity < v_size THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Capacity cannot be lower than the household size of the active allocation.';
  END IF;

  SELECT MIN(allocdt) INTO v_first FROM allocations WHERE unit_no = NEW.unit_no;
  IF v_first IS NOT NULL AND NEW.recdate > v_first THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be after the unit''s first allocation.';
  END IF;
END$$

CREATE TRIGGER trg_allocations_bi BEFORE INSERT ON allocations FOR EACH ROW
BEGIN
  DECLARE v_appstat VARCHAR(3);
  DECLARE v_decdate DATE;
  DECLARE v_size    SMALLINT;
  DECLARE v_ustat   VARCHAR(3);
  DECLARE v_recdate DATE;
  DECLARE v_cap     SMALLINT;

  SELECT statcode, decdate, hhsize INTO v_appstat, v_decdate, v_size
    FROM applications WHERE app_no = NEW.app_no;
  SELECT statcode, recdate, capacity INTO v_ustat, v_recdate, v_cap
    FROM housingunits WHERE unit_no = NEW.unit_no;

  IF v_appstat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved placement application can be allocated a unit.';
  END IF;
  IF NEW.allocdt > CURDATE() OR NEW.moveindt > CURDATE() OR NEW.enddate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, move-in and end dates cannot be in the future.';
  END IF;
  IF NEW.allocdt < v_decdate THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the approval date.';
  END IF;
  IF NEW.allocdt < v_recdate THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the unit''s record date.';
  END IF;
  -- capacity is checked against the size saved on the application
  IF v_size > v_cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit''s capacity is below the household size on the application.';
  END IF;
  IF NEW.statcode IN ('RSV','OCC') AND v_ustat <> 'AVL' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit is not Available.';
  END IF;

  
  IF EXISTS (SELECT 1 FROM allocations a
              WHERE a.unit_no = NEW.unit_no
                AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit already has an allocation in that period; the earlier one must end first.';
  END IF;
  IF EXISTS (SELECT 1 FROM allocations a
              WHERE a.app_no = NEW.app_no
                AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application already holds a unit in that period.';
  END IF;
END$$

CREATE TRIGGER trg_allocations_bu BEFORE UPDATE ON allocations FOR EACH ROW
BEGIN
  DECLARE v_decdate DATE;
  DECLARE v_recdate DATE;

  IF NEW.alloc_no <> OLD.alloc_no OR NEW.app_no <> OLD.app_no OR NEW.unit_no <> OLD.unit_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, application and unit references cannot be changed. Delete an erroneous allocation and create the correct one.';
  END IF;
  -- allowed changes: Reserved -> Occupied or Canceled, Occupied -> Ended
  IF NEW.statcode <> OLD.statcode AND NOT (
       (OLD.statcode = 'RSV' AND NEW.statcode IN ('OCC','CAN'))
    OR (OLD.statcode = 'OCC' AND NEW.statcode = 'END')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That allocation state change is not permitted.';
  END IF;
  -- ended and canceled allocations are history: only remarks may change
  IF OLD.statcode IN ('END','CAN') AND (
       NEW.allocdt <> OLD.allocdt
    OR NEW.enddate IS NULL OR NEW.enddate <> OLD.enddate
    OR (OLD.moveindt IS NULL AND NEW.moveindt IS NOT NULL)
    OR (OLD.moveindt IS NOT NULL AND (NEW.moveindt IS NULL OR NEW.moveindt <> OLD.moveindt))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Dates of an ended or canceled allocation are kept as history and cannot be edited.';
  END IF;
  IF NEW.allocdt > CURDATE() OR NEW.moveindt > CURDATE() OR NEW.enddate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, move-in and end dates cannot be in the future.';
  END IF;

  -- a corrected allocation date must still fit the approval, the unit and the history
  IF NEW.allocdt <> OLD.allocdt THEN
    SELECT decdate INTO v_decdate FROM applications WHERE app_no = NEW.app_no;
    SELECT recdate INTO v_recdate FROM housingunits WHERE unit_no = NEW.unit_no;
    IF NEW.allocdt < v_decdate OR NEW.allocdt < v_recdate THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the approval date or the unit''s record date.';
    END IF;
    IF EXISTS (SELECT 1 FROM allocations a
                WHERE a.alloc_no <> NEW.alloc_no
                  AND (a.unit_no = NEW.unit_no OR a.app_no = NEW.app_no)
                  AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                  AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The corrected date overlaps another allocation of this unit or application.';
    END IF;
  END IF;
END$$

-- MEMBER 2 PROCEDURES USED BY THE APP -------------------------
-- Housing Unit procedures
--   Create  sp_unit_create
--   Read    sp_unit_read
--   Update  sp_unit_update
--   Delete  sp_unit_delete
--   Search  sp_unit_search
--
-- Allocation procedures
--   Create  sp_alloc_reserve
--   Read    sp_alloc_read
--   Update  sp_alloc_movein
--           sp_alloc_end
--           sp_alloc_cancel
--           sp_alloc_correct
--   Delete  sp_alloc_delete_erroneous
--   Search  sp_alloc_search
--   Lists   sp_alloc_eligible_apps
--           sp_alloc_eligible_units




CREATE PROCEDURE sp_unit_create(
    IN p_unit_no VARCHAR(20), IN p_projcode VARCHAR(12), IN p_address VARCHAR(200),
    IN p_brgycode VARCHAR(12), IN p_typecode VARCHAR(3), IN p_floorar DECIMAL(7,2),
    IN p_capacity SMALLINT, IN p_recdate DATE, IN p_statcode VARCHAR(3))
BEGIN
  IF EXISTS (SELECT 1 FROM housingunits WHERE unit_no = TRIM(p_unit_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That unit reference is already registered.';
  END IF;
  INSERT INTO housingunits (unit_no, projcode, address, brgycode, typecode,
                            floorar, capacity, statcode, recdate)
  VALUES (TRIM(p_unit_no), p_projcode, TRIM(p_address), p_brgycode, p_typecode,
          p_floorar, p_capacity, COALESCE(p_statcode, 'AVL'), p_recdate);
END$$


CREATE PROCEDURE sp_unit_read(IN p_unit_no VARCHAR(20))
BEGIN
  SELECT h.unit_no, h.projcode, p.projname, h.address, h.brgycode, b.brgyname,
         h.typecode, t.typename, h.floorar, h.capacity, h.statcode, s.statname, h.recdate
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN barangays b ON b.brgycode = h.brgycode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
   WHERE h.unit_no = p_unit_no;

  SELECT al.alloc_no, al.app_no, ap.hh_no, hh.rep_last, hh.rep_frst,
         al.allocdt, al.moveindt, al.enddate, st.statname, al.remarks
    FROM allocations al
    JOIN applications ap ON ap.app_no = al.app_no
    JOIN households   hh ON hh.hh_no  = ap.hh_no
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE al.unit_no = p_unit_no
   ORDER BY al.allocdt DESC, al.alloc_no DESC;
END$$


CREATE PROCEDURE sp_unit_update(
    IN p_unit_no VARCHAR(20),
    -- new values from the edit form
    IN p_projcode VARCHAR(12), IN p_address VARCHAR(200), IN p_brgycode VARCHAR(12),
    IN p_typecode VARCHAR(3), IN p_floorar DECIMAL(7,2), IN p_capacity SMALLINT,
    IN p_recdate DATE, IN p_statcode VARCHAR(3),
    -- the values the form loaded with sp_unit_read
    IN p_old_projcode VARCHAR(12), IN p_old_address VARCHAR(200), IN p_old_brgycode VARCHAR(12),
    IN p_old_typecode VARCHAR(3), IN p_old_floorar DECIMAL(7,2), IN p_old_capacity SMALLINT,
    IN p_old_recdate DATE, IN p_old_statcode VARCHAR(3))
BEGIN
  IF p_statcode IN ('RSV','OCC') AND p_statcode <> p_old_statcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved and Occupied are set only through the allocation procedures.';
  END IF;

  UPDATE housingunits
     SET projcode = p_projcode, address = TRIM(p_address), brgycode = p_brgycode,
         typecode = p_typecode, floorar = p_floorar, capacity = p_capacity,
         recdate = p_recdate, statcode = p_statcode
   WHERE unit_no  = p_unit_no
     AND projcode = p_old_projcode AND address  = p_old_address
     AND brgycode = p_old_brgycode AND typecode = p_old_typecode
     AND floorar  = p_old_floorar  AND capacity = p_old_capacity
     AND recdate  = p_old_recdate  AND statcode = p_old_statcode;

  -- 0 rows: the unit no longer has the values the form loaded
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this unit after you opened it. Reload it and try again.';
  END IF;
END$$


CREATE PROCEDURE sp_unit_delete(IN p_unit_no VARCHAR(20))
BEGIN
  IF EXISTS (SELECT 1 FROM allocations WHERE unit_no = p_unit_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit has allocation history and cannot be deleted. Set it to Retired instead.';
  END IF;
  DELETE FROM housingunits WHERE unit_no = p_unit_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit no longer exists.';
  END IF;
END$$


CREATE PROCEDURE sp_unit_search(
    IN p_unit_no VARCHAR(20), IN p_project VARCHAR(100), IN p_brgy VARCHAR(100),
    IN p_typecode VARCHAR(3), IN p_min_capacity SMALLINT, IN p_statcode VARCHAR(3))
BEGIN
  SELECT h.unit_no, h.projcode, p.projname, h.address, b.brgyname,
         t.typename, h.floorar, h.capacity, s.statname, h.recdate
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN barangays b ON b.brgycode = h.brgycode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
   WHERE (p_unit_no      IS NULL OR h.unit_no LIKE CONCAT(p_unit_no, '%'))
     AND (p_project      IS NULL OR h.projcode = p_project OR p.projname LIKE CONCAT('%', p_project, '%'))
     AND (p_brgy         IS NULL OR h.brgycode = p_brgy    OR b.brgyname LIKE CONCAT('%', p_brgy, '%'))
     AND (p_typecode     IS NULL OR h.typecode = p_typecode)
     AND (p_min_capacity IS NULL OR h.capacity >= p_min_capacity)
     AND (p_statcode     IS NULL OR h.statcode = p_statcode)
   ORDER BY p.projname, h.unit_no;
END$$


CREATE PROCEDURE sp_alloc_reserve(
    IN p_alloc_no VARCHAR(20), IN p_app_no VARCHAR(20), IN p_unit_no VARCHAR(20),
    IN p_allocdt DATE, IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM allocations WHERE alloc_no = TRIM(p_alloc_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That allocation reference already exists.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM placementapps WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only placement applications can be allocated a unit.';
  END IF;

  INSERT INTO allocations (alloc_no, app_no, unit_no, allocdt, statcode, remarks)
  VALUES (TRIM(p_alloc_no), p_app_no, p_unit_no, p_allocdt, 'RSV', p_remarks);

  -- Only changes the unit if it is still Available. If another user reserved
  -- it a moment ago, 0 rows change and this whole reservation is rolled back.
  UPDATE housingunits SET statcode = 'RSV'
   WHERE unit_no = p_unit_no AND statcode = 'AVL';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit is no longer Available. Choose another unit.';
  END IF;

  COMMIT;
END$$


CREATE PROCEDURE sp_alloc_read(IN p_alloc_no VARCHAR(20))
BEGIN
  SELECT al.alloc_no, al.app_no, ap.hh_no, hh.rep_last, hh.rep_frst, ap.hhsize,
         al.unit_no, p.projname, h.capacity, al.allocdt, al.moveindt, al.enddate,
         al.statcode, st.statname, al.remarks
    FROM allocations al
    JOIN applications ap ON ap.app_no   = al.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN housingunits h  ON h.unit_no   = al.unit_no
    JOIN projects     p  ON p.projcode  = h.projcode
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE al.alloc_no = p_alloc_no;
END$$


CREATE PROCEDURE sp_alloc_movein(IN p_alloc_no VARCHAR(20), IN p_moveindt DATE,
                                 IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'OCC', moveindt = p_moveindt,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'RSV';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Reserved. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'OCC'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_end(IN p_alloc_no VARCHAR(20), IN p_enddate DATE,
                              IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'END', enddate = p_enddate,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'OCC';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Occupied. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'AVL'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_cancel(IN p_alloc_no VARCHAR(20), IN p_enddate DATE,
                                 IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'CAN', enddate = p_enddate,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'RSV';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Reserved. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'AVL'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$


CREATE PROCEDURE sp_alloc_correct(
    IN p_alloc_no VARCHAR(20),
    IN p_old_allocdt DATE, IN p_old_moveindt DATE,
    IN p_new_allocdt DATE, IN p_new_moveindt DATE, IN p_remarks VARCHAR(500))
BEGIN
  UPDATE allocations SET allocdt = p_new_allocdt, moveindt = p_new_moveindt, remarks = p_remarks
   WHERE alloc_no = p_alloc_no
     AND statcode IN ('RSV','OCC')
     AND allocdt = p_old_allocdt
     AND (moveindt = p_old_moveindt OR (moveindt IS NULL AND p_old_moveindt IS NULL));
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation was changed or closed after you opened it. Reload it and try again.';
  END IF;
END$$


CREATE PROCEDURE sp_alloc_delete_erroneous(IN p_alloc_no VARCHAR(20), IN p_confirm_erroneous BOOLEAN)
BEGIN
  DECLARE v_unit VARCHAR(20) DEFAULT NULL;
  DECLARE v_stat VARCHAR(3)  DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_confirm_erroneous IS NULL OR p_confirm_erroneous = FALSE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm the allocation was entered in error. Use End or Cancel for a real move-out or canceled reservation.';
  END IF;

  START TRANSACTION;
  SELECT unit_no, statcode INTO v_unit, v_stat FROM allocations WHERE alloc_no = p_alloc_no;
  IF v_unit IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation no longer exists.';
  END IF;

  DELETE FROM allocations WHERE alloc_no = p_alloc_no;
  -- if the deleted allocation was holding the unit, make the unit available again
  IF v_stat IN ('RSV','OCC') THEN
    UPDATE housingunits SET statcode = 'AVL' WHERE unit_no = v_unit;
  END IF;
  COMMIT;
END$$


CREATE PROCEDURE sp_alloc_search(
    IN p_alloc_no VARCHAR(20), IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16),
    IN p_unit_no VARCHAR(20), IN p_from DATE, IN p_to DATE, IN p_statcode VARCHAR(3))
BEGIN
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  SELECT al.alloc_no, al.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         al.unit_no, al.allocdt, al.moveindt, al.enddate, st.statname
    FROM allocations al
    JOIN applications ap ON ap.app_no   = al.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE (p_alloc_no IS NULL OR al.alloc_no = p_alloc_no)
     AND (p_app_no   IS NULL OR al.app_no   = p_app_no)
     AND (p_hh_no    IS NULL OR ap.hh_no    = p_hh_no)
     AND (p_unit_no  IS NULL OR al.unit_no  = p_unit_no)
     AND (p_from     IS NULL OR al.allocdt >= p_from)
     AND (p_to       IS NULL OR al.allocdt <= p_to)
     AND (p_statcode IS NULL OR al.statcode = p_statcode)
   ORDER BY al.allocdt DESC, al.alloc_no DESC;
END$$


CREATE PROCEDURE sp_alloc_eligible_apps()
BEGIN
  SELECT ap.app_no, ap.hh_no, CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         ap.hhsize, ap.decdate, pl.needby
    FROM applications ap
    JOIN placementapps pl ON pl.app_no = ap.app_no
    JOIN households    hh ON hh.hh_no  = ap.hh_no
   WHERE ap.statcode = 'APR'
     AND NOT EXISTS (SELECT 1 FROM allocations al
                      WHERE al.app_no = ap.app_no AND al.statcode IN ('RSV','OCC'))
   ORDER BY ap.decdate, ap.app_no;
END$$

CREATE PROCEDURE sp_alloc_eligible_units(IN p_app_no VARCHAR(20))
BEGIN
  SELECT h.unit_no, p.projname, h.address, t.typename, h.floorar, h.capacity
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN applications ap ON ap.app_no = p_app_no
   WHERE h.statcode = 'AVL'
     AND h.capacity >= ap.hhsize
   ORDER BY p.projname, h.unit_no;
END$$


CREATE PROCEDURE sp_report2_unit_allocation_activity(
    IN p_from DATE, IN p_to DATE, IN p_unit_no VARCHAR(20), IN p_projcode VARCHAR(12),
    IN p_typecode VARCHAR(3), IN p_alloc_stat VARCHAR(3), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum allocation count must be a whole number of 0 or more.';
  END IF;
  SELECT h.unit_no, h.projcode, p.projname, t.typename, s.statname AS current_unit_state,
         COUNT(al.alloc_no)        AS allocation_count,
         COUNT(DISTINCT al.app_no) AS distinct_applications,
         MIN(al.allocdt)           AS first_allocation,
         MAX(al.allocdt)           AS last_allocation
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
    LEFT JOIN allocations al
           ON al.unit_no = h.unit_no
          AND al.allocdt >= p_from AND al.allocdt <= p_to
          AND (p_alloc_stat IS NULL OR al.statcode = p_alloc_stat)
   WHERE h.recdate <= p_to
     AND (p_unit_no  IS NULL OR h.unit_no  = p_unit_no)
     AND (p_projcode IS NULL OR h.projcode = p_projcode)
     AND (p_typecode IS NULL OR h.typecode = p_typecode)
   GROUP BY h.unit_no, h.projcode, p.projname, t.typename, s.statname
  HAVING COUNT(al.alloc_no) >= p_min_count
   ORDER BY allocation_count DESC, h.unit_no;
END$$

-- MEMBER 1 PROCEDURES ---------------------------------------

-- Household procedures
--   Create  sp_household_matches      (possible matches to review first)
--           sp_household_create
--   Read    sp_household_read
--   Update  sp_household_update
--   Delete  sp_household_delete
--   Search  sp_household_search
-- Report 1  sp_report1_household_participation
--
-- Used by create and update only: sp_household_check
-- (shared triggers already block future dates and a changed hh_no)

CREATE PROCEDURE sp_household_check(
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE)
BEGIN
  IF COALESCE(TRIM(p_rep_last), '') = '' OR COALESCE(TRIM(p_rep_frst), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the representative''s family name and given name.';
  END IF;
  IF COALESCE(TRIM(p_address), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the household address.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM barangays WHERE brgycode = p_brgycode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized barangay.';
  END IF;
  IF p_hhsize IS NULL OR p_hhsize <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Household size must be a whole number greater than 0.';
  END IF;
  IF p_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Income cannot be negative.';
  END IF;
  -- known income (0 allowed) needs its date; unknown income has none
  IF (p_income IS NULL) <> (p_incdate IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter income and income date together, or leave both blank.';
  END IF;
END$$


CREATE PROCEDURE sp_household_matches(
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_phone VARCHAR(30))
BEGIN
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname, h.phone
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE (h.rep_last = TRIM(p_rep_last) AND h.rep_frst = TRIM(p_rep_frst))
      OR h.address = TRIM(p_address)
      OR h.phone = NULLIF(TRIM(p_phone), '')
   ORDER BY h.hh_no;
END$$


CREATE PROCEDURE sp_household_create(
    IN p_hh_no VARCHAR(16), IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100),
    IN p_address VARCHAR(200), IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE, IN p_phone VARCHAR(30),
    IN p_regdate DATE,
    IN p_confirm_new BOOLEAN)   -- TRUE after staff reviewed the possible matches
BEGIN
  IF COALESCE(TRIM(p_hh_no), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the household reference.';
  END IF;
  IF EXISTS (SELECT 1 FROM households WHERE hh_no = TRIM(p_hh_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That household reference is already registered.';
  END IF;
  IF p_regdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the registration date.';
  END IF;
  CALL sp_household_check(p_rep_last, p_rep_frst, p_address, p_brgycode,
                          p_hhsize, p_income, p_incdate);
  IF p_confirm_new IS NOT TRUE AND EXISTS (SELECT 1 FROM households
        WHERE (rep_last = TRIM(p_rep_last) AND rep_frst = TRIM(p_rep_frst))
           OR address = TRIM(p_address)
           OR phone = NULLIF(TRIM(p_phone), '')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Possible matching households found. Review them, then confirm this is a new household.';
  END IF;

  INSERT INTO households (hh_no, rep_last, rep_frst, address, brgycode,
                          hhsize, income, incdate, phone, regdate)
  VALUES (TRIM(p_hh_no), TRIM(p_rep_last), TRIM(p_rep_frst), TRIM(p_address), p_brgycode,
          p_hhsize, p_income, p_incdate, NULLIF(TRIM(p_phone), ''), p_regdate);
END$$


CREATE PROCEDURE sp_household_read(IN p_hh_no VARCHAR(16))
BEGIN
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname,
         h.hhsize, h.income, h.incdate, h.phone, h.regdate
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE h.hh_no = p_hh_no;

  -- application references of this household
  SELECT a.app_no, a.appdate, a.aidtype, a.statcode, s.statname, a.decdate
    FROM applications a
    JOIN appstats s ON s.statcode = a.statcode
   WHERE a.hh_no = p_hh_no
   ORDER BY a.appdate, a.app_no;
END$$


CREATE PROCEDURE sp_household_update(
    IN p_hh_no VARCHAR(16),
    -- new values from the edit form
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2),
    IN p_incdate DATE, IN p_phone VARCHAR(30),
    -- the values the form loaded with sp_household_read
    IN p_old_rep_last VARCHAR(80), IN p_old_rep_frst VARCHAR(100), IN p_old_address VARCHAR(200),
    IN p_old_brgycode VARCHAR(12), IN p_old_hhsize SMALLINT, IN p_old_income DECIMAL(12,2),
    IN p_old_incdate DATE, IN p_old_phone VARCHAR(30))
BEGIN
  DECLARE v_same INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  CALL sp_household_check(p_rep_last, p_rep_frst, p_address, p_brgycode,
                          p_hhsize, p_income, p_incdate);
  START TRANSACTION;

  -- lock the row and make sure it still has the values the form loaded
  -- (<=> also matches blanks; BINARY also notices capital letter changes)
  SELECT COUNT(*) INTO v_same
    FROM households
   WHERE hh_no = p_hh_no
     AND CAST(rep_last AS BINARY) <=> CAST(p_old_rep_last AS BINARY)
     AND CAST(rep_frst AS BINARY) <=> CAST(p_old_rep_frst AS BINARY)
     AND CAST(address  AS BINARY) <=> CAST(p_old_address  AS BINARY)
     AND brgycode <=> p_old_brgycode
     AND hhsize   <=> p_old_hhsize
     AND income   <=> p_old_income
     AND incdate  <=> p_old_incdate
     AND CAST(phone AS BINARY) <=> CAST(p_old_phone AS BINARY)
     FOR UPDATE;
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this household after you opened it. Reload it and try again.';
  END IF;

  -- only the current profile changes; applications keep their own saved details
  UPDATE households
     SET rep_last = TRIM(p_rep_last), rep_frst = TRIM(p_rep_frst), address = TRIM(p_address),
         brgycode = p_brgycode, hhsize = p_hhsize, income = p_income, incdate = p_incdate,
         phone = NULLIF(TRIM(p_phone), '')
   WHERE hh_no = p_hh_no;

  COMMIT;
END$$


CREATE PROCEDURE sp_household_delete(IN p_hh_no VARCHAR(16), IN p_confirm_erroneous BOOLEAN)
BEGIN
  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this registration was entered in error.';
  END IF;
  IF EXISTS (SELECT 1 FROM applications WHERE hh_no = p_hh_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This household has applications and cannot be deleted.';
  END IF;
  DELETE FROM households WHERE hh_no = p_hh_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This household no longer exists.';
  END IF;
END$$


CREATE PROCEDURE sp_household_search(IN p_keyword VARCHAR(200))
BEGIN
  -- a blank keyword lists every household
  SET p_keyword = COALESCE(TRIM(p_keyword), '');
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname,
         h.hhsize, h.income, h.incdate, h.phone, h.regdate
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE p_keyword = ''
      OR LOCATE(p_keyword, h.hh_no)    > 0
      OR LOCATE(p_keyword, h.rep_last) > 0
      OR LOCATE(p_keyword, h.rep_frst) > 0
      OR LOCATE(p_keyword, h.address)  > 0
      OR LOCATE(p_keyword, h.brgycode) > 0
      OR LOCATE(p_keyword, b.brgyname) > 0
      OR LOCATE(p_keyword, h.phone)    > 0
   ORDER BY h.rep_last, h.rep_frst, h.hh_no;
END$$


CREATE PROCEDURE sp_report1_household_participation(
    IN p_from DATE, IN p_to DATE, IN p_hh_no VARCHAR(16), IN p_rep_last VARCHAR(80),
    IN p_brgycode VARCHAR(12), IN p_aidtype VARCHAR(20), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum application count must be a whole number of 0 or more.';
  END IF;
  -- a blank filter means no restriction
  SET p_hh_no    = NULLIF(TRIM(p_hh_no), '');
  SET p_rep_last = NULLIF(TRIM(p_rep_last), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  -- application filters stay in ON so households with no applications are kept
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.brgycode, b.brgyname,
         COUNT(a.app_no)           AS application_count,
         COUNT(DISTINCT a.aidtype) AS stream_count
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
    LEFT JOIN applications a
           ON a.hh_no = h.hh_no
          AND a.appdate >= p_from AND a.appdate <= p_to
          AND (p_aidtype IS NULL OR a.aidtype = p_aidtype)
   WHERE h.regdate <= p_to
     AND (p_hh_no    IS NULL OR h.hh_no = p_hh_no)
     AND (p_rep_last IS NULL OR LOCATE(p_rep_last, h.rep_last) > 0)
     AND (p_brgycode IS NULL OR h.brgycode = p_brgycode)
   GROUP BY h.hh_no, h.rep_last, h.rep_frst, h.brgycode, b.brgyname
  HAVING COUNT(a.app_no) >= p_min_count
   ORDER BY application_count DESC, h.hh_no;
END$$

-- MEMBER 3 PROCEDURES ---------------------------------------
-- Put Member 3's procedures here (applications, placementapps, repairapps).
-- Extra application triggers can go here too.

-- Application procedures
--   Create  sp_application_create
--   Read    sp_application_read
--   Update  sp_application_update    (snapshot + stream details)
--           sp_application_decide    (state / decision date)
--   Delete  sp_application_delete
--   Search  sp_application_search
-- Report 3  sp_report3_applications_by_locality
--
-- Used by create and update only: sp_application_check
-- (the shared triggers already block future dates, a changed app_no,
--  approval without stream details, and edits once allocations/releases exist)

CREATE PROCEDURE sp_application_check(
    IN p_hh_no VARCHAR(16), IN p_appdate DATE, IN p_aidtype VARCHAR(20),
    IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2), IN p_incdate DATE,
    IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500))
BEGIN
  DECLARE v_reg DATE DEFAULT NULL;

  SELECT regdate INTO v_reg FROM households WHERE hh_no = p_hh_no;
  IF v_reg IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose an existing registered household.';
  END IF;
  IF p_appdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the application date.';
  END IF;
  IF p_appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be earlier than the household registration date.';
  END IF;
  IF p_appdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be in the future.';
  END IF;
  IF p_aidtype IS NULL OR p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;
  IF p_hhsize IS NULL OR p_hhsize <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Household size must be a whole number greater than 0.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM barangays WHERE brgycode = p_brgycode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized barangay.';
  END IF;
  IF p_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Income cannot be negative.';
  END IF;
  -- known income (0 allowed) needs its date; unknown income has none
  IF (p_income IS NULL) <> (p_incdate IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter income and income date together, or leave both blank.';
  END IF;
  IF p_incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The income date cannot be in the future.';
  END IF;

  -- stream details: complete for the chosen stream, blank for the other
  IF p_aidtype = 'HousingPlacement' THEN
    IF COALESCE(TRIM(p_fromaddr), '') = '' OR p_needby IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A placement request needs the originating address and the requested placement date.';
    END IF;
    IF COALESCE(TRIM(p_propref), '') <> '' OR COALESCE(TRIM(p_workdesc), '') <> '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Repair details must be blank for a placement request.';
    END IF;
  ELSE
    IF COALESCE(TRIM(p_propref), '') = '' OR COALESCE(TRIM(p_workdesc), '') = '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A repair request needs the property reference and the work description.';
    END IF;
    IF COALESCE(TRIM(p_fromaddr), '') <> '' OR p_needby IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement details must be blank for a repair request.';
    END IF;
  END IF;
END$$


-- Saves the application (state Submitted) and its stream details together.
-- Leave p_app_no blank to have the next number issued (HA-year-00000).
CREATE PROCEDURE sp_application_create(
    IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16), IN p_appdate DATE,
    IN p_aidtype VARCHAR(20), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE, IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500))
BEGIN
  DECLARE v_no VARCHAR(20);
  DECLARE v_n  INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  CALL sp_application_check(p_hh_no, p_appdate, p_aidtype, p_hhsize, p_income,
                            p_incdate, p_brgycode, p_fromaddr, p_needby, p_propref, p_workdesc);

  START TRANSACTION;

  IF COALESCE(TRIM(p_app_no), '') = '' THEN
    SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(app_no, '-', -1) AS UNSIGNED)), 0) + 1
      INTO v_n FROM applications;
    SET v_no = CONCAT('HA-', YEAR(p_appdate), '-', LPAD(v_n, 5, '0'));
  ELSE
    SET v_no = TRIM(p_app_no);
    IF EXISTS (SELECT 1 FROM applications WHERE app_no = v_no) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That application reference already exists.';
    END IF;
  END IF;

  INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate,
                            hhsize, income, incdate, brgycode)
  VALUES (v_no, p_hh_no, p_appdate, p_aidtype, 'SUB', NULL,
          p_hhsize, p_income, p_incdate, p_brgycode);

  IF p_aidtype = 'HousingPlacement' THEN
    INSERT INTO placementapps (app_no, fromaddr, needby)
    VALUES (v_no, TRIM(p_fromaddr), p_needby);
  ELSE
    INSERT INTO repairapps (app_no, propref, workdesc)
    VALUES (v_no, TRIM(p_propref), TRIM(p_workdesc));
  END IF;

  COMMIT;
  SELECT v_no AS app_no;     -- the number that was issued
END$$


-- Result 1: the application and its stream details
-- Result 2: linked allocations (view only)
-- Result 3: linked releases (view only)
CREATE PROCEDURE sp_application_read(IN p_app_no VARCHAR(20))
BEGIN
  SELECT a.app_no, a.hh_no, h.rep_last, h.rep_frst, a.appdate, a.aidtype,
         a.statcode, s.statname, a.decdate,
         a.hhsize, a.income, a.incdate, a.brgycode, b.brgyname,
         p.fromaddr, p.needby, r.propref, r.workdesc
    FROM applications a
    JOIN households h ON h.hh_no    = a.hh_no
    JOIN barangays  b ON b.brgycode = a.brgycode
    JOIN appstats   s ON s.statcode = a.statcode
    LEFT JOIN placementapps p ON p.app_no = a.app_no
    LEFT JOIN repairapps    r ON r.app_no = a.app_no
   WHERE a.app_no = p_app_no;

  SELECT al.alloc_no, al.unit_no, al.allocdt, st.statname, al.moveindt, al.enddate
    FROM allocations al
    JOIN allocstats st ON st.statcode = al.statcode
   WHERE al.app_no = p_app_no
   ORDER BY al.allocdt DESC, al.alloc_no DESC;

  SELECT rl.rel_no, rl.reldate, pu.purpname, rl.reltype,
         c.amount, pm.modename, c.payref,
         i.itemname, k.qty, i.measure
    FROM releases rl
    JOIN purposes pu ON pu.purpcode = rl.purpcode
    LEFT JOIN cashreleases   c  ON c.rel_no    = rl.rel_no
    LEFT JOIN paymodes       pm ON pm.modecode = c.modecode
    LEFT JOIN inkindreleases k  ON k.rel_no    = rl.rel_no
    LEFT JOIN items          i  ON i.itemcode  = k.itemcode
   WHERE rl.app_no = p_app_no
   ORDER BY rl.reldate DESC, rl.rel_no DESC;
END$$


-- Corrects the application-time facts and the stream details.
-- The household, stream, number and state are NOT changed here.
CREATE PROCEDURE sp_application_update(
    IN p_app_no VARCHAR(20),
    -- new values from the edit form
    IN p_appdate DATE, IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2),
    IN p_incdate DATE, IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500),
    -- the values the form loaded with sp_application_read
    IN p_old_appdate DATE, IN p_old_hhsize SMALLINT, IN p_old_income DECIMAL(12,2),
    IN p_old_incdate DATE, IN p_old_brgycode VARCHAR(12),
    IN p_old_fromaddr VARCHAR(200), IN p_old_needby DATE,
    IN p_old_propref VARCHAR(60), IN p_old_workdesc VARCHAR(500))
BEGIN
  DECLARE v_hh   VARCHAR(16) DEFAULT NULL;
  DECLARE v_type VARCHAR(20) DEFAULT NULL;
  DECLARE v_dec  DATE        DEFAULT NULL;
  DECLARE v_same INT         DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;

  -- lock the row and make sure it still has the values the form loaded
  SELECT hh_no, aidtype, decdate INTO v_hh, v_type, v_dec
    FROM applications
   WHERE app_no   = p_app_no
     AND appdate  <=> p_old_appdate
     AND hhsize   <=> p_old_hhsize
     AND income   <=> p_old_income
     AND incdate  <=> p_old_incdate
     AND brgycode <=> p_old_brgycode
     FOR UPDATE;
  IF v_type IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this application after you opened it. Reload it and try again.';
  END IF;

  IF v_type = 'HousingPlacement' THEN
    SELECT COUNT(*) INTO v_same FROM placementapps
     WHERE app_no = p_app_no
       AND CAST(fromaddr AS BINARY) <=> CAST(p_old_fromaddr AS BINARY)
       AND needby <=> p_old_needby
       FOR UPDATE;
  ELSE
    SELECT COUNT(*) INTO v_same FROM repairapps
     WHERE app_no = p_app_no
       AND CAST(propref  AS BINARY) <=> CAST(p_old_propref  AS BINARY)
       AND CAST(workdesc AS BINARY) <=> CAST(p_old_workdesc AS BINARY)
       FOR UPDATE;
  END IF;
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed this application after you opened it. Reload it and try again.';
  END IF;

  CALL sp_application_check(v_hh, p_appdate, v_type, p_hhsize, p_income,
                            p_incdate, p_brgycode, p_fromaddr, p_needby, p_propref, p_workdesc);

  IF v_dec IS NOT NULL AND p_appdate > v_dec THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be later than its decision date.';
  END IF;

  -- once a unit or a release depends on the approval, keep the saved facts intact
  IF (NOT (p_appdate <=> p_old_appdate) OR NOT (p_hhsize <=> p_old_hhsize)
      OR NOT (p_income <=> p_old_income) OR NOT (p_incdate <=> p_old_incdate)
      OR NOT (p_brgycode <=> p_old_brgycode))
     AND (EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
          OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocations or releases depend on this application, so its date and application-time household facts cannot be changed. Only the request details may be corrected.';
  END IF;

  UPDATE applications
     SET appdate = p_appdate, hhsize = p_hhsize, income = p_income,
         incdate = p_incdate, brgycode = p_brgycode
   WHERE app_no = p_app_no;

  IF v_type = 'HousingPlacement' THEN
    UPDATE placementapps SET fromaddr = TRIM(p_fromaddr), needby = p_needby
     WHERE app_no = p_app_no;
  ELSE
    UPDATE repairapps SET propref = TRIM(p_propref), workdesc = TRIM(p_workdesc)
     WHERE app_no = p_app_no;
  END IF;

  COMMIT;
END$$


-- Changes the state and records the decision date (Approved / Rejected need one).
CREATE PROCEDURE sp_application_decide(
    IN p_app_no VARCHAR(20), IN p_new_statcode VARCHAR(3), IN p_decdate DATE,
    -- the values the form loaded with sp_application_read
    IN p_old_statcode VARCHAR(3), IN p_old_decdate DATE)
BEGIN
  DECLARE v_appdate DATE DEFAULT NULL;
  DECLARE v_decided BOOLEAN;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF NOT EXISTS (SELECT 1 FROM appstats WHERE statcode = p_new_statcode AND active = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized application state.';
  END IF;
  IF p_new_statcode = p_old_statcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application already has that state.';
  END IF;
  SET v_decided = p_new_statcode IN ('APR', 'REJ');

  START TRANSACTION;

  SELECT appdate INTO v_appdate
    FROM applications
   WHERE app_no  = p_app_no
     AND statcode = p_old_statcode
     AND decdate <=> p_old_decdate
     FOR UPDATE;
  IF v_appdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this application after you opened it. Reload it and try again.';
  END IF;

  IF v_decided THEN
    IF p_decdate IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Approved and Rejected applications need a decision date.';
    END IF;
    IF p_decdate < v_appdate THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The decision date cannot be earlier than the application date.';
    END IF;
    IF p_decdate > CURDATE() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The decision date cannot be in the future.';
    END IF;
  END IF;

  IF EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
     OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocations or releases depend on this application, so its state cannot be changed.';
  END IF;

  UPDATE applications
     SET statcode = p_new_statcode,
         decdate  = IF(v_decided, p_decdate, NULL)
   WHERE app_no = p_app_no;

  COMMIT;
END$$


-- Only for an application entered in error with nothing depending on it.
CREATE PROCEDURE sp_application_delete(IN p_app_no VARCHAR(20), IN p_confirm_erroneous BOOLEAN)
BEGIN
  DECLARE v_found INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this application was entered in error.';
  END IF;

  START TRANSACTION;

  SELECT COUNT(*) INTO v_found FROM applications WHERE app_no = p_app_no FOR UPDATE;
  IF v_found = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application no longer exists.';
  END IF;
  IF EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
     OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application has allocations or releases and cannot be deleted.';
  END IF;

  DELETE FROM placementapps WHERE app_no = p_app_no;
  DELETE FROM repairapps    WHERE app_no = p_app_no;
  DELETE FROM applications  WHERE app_no = p_app_no;

  COMMIT;
END$$


-- Blank filters mean "no restriction". p_date_basis: 'APP' (default) or 'DEC'.
CREATE PROCEDURE sp_application_search(
    IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16), IN p_rep_name VARCHAR(100),
    IN p_date_basis VARCHAR(3), IN p_from DATE, IN p_to DATE,
    IN p_aidtype VARCHAR(20), IN p_brgycode VARCHAR(12), IN p_statcode VARCHAR(3))
BEGIN
  SET p_app_no   = NULLIF(TRIM(p_app_no), '');
  SET p_hh_no    = NULLIF(TRIM(p_hh_no), '');
  SET p_rep_name = NULLIF(TRIM(p_rep_name), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_statcode = NULLIF(TRIM(p_statcode), '');
  SET p_date_basis = COALESCE(NULLIF(TRIM(p_date_basis), ''), 'APP');

  IF p_date_basis NOT IN ('APP', 'DEC') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The date basis must be APP (application date) or DEC (decision date).';
  END IF;
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT a.app_no, a.hh_no, CONCAT(h.rep_last, ', ', h.rep_frst) AS representative,
         a.appdate, a.aidtype, a.hhsize, a.brgycode, b.brgyname,
         s.statname, a.decdate
    FROM applications a
    JOIN households h ON h.hh_no    = a.hh_no
    JOIN barangays  b ON b.brgycode = a.brgycode
    JOIN appstats   s ON s.statcode = a.statcode
   WHERE (p_app_no   IS NULL OR LOCATE(p_app_no, a.app_no) > 0)
     AND (p_hh_no    IS NULL OR LOCATE(p_hh_no, a.hh_no)   > 0)
     AND (p_rep_name IS NULL OR LOCATE(p_rep_name, h.rep_last) > 0
                             OR LOCATE(p_rep_name, h.rep_frst) > 0)
     AND (p_from IS NULL OR IF(p_date_basis = 'DEC', a.decdate, a.appdate) >= p_from)
     AND (p_to   IS NULL OR IF(p_date_basis = 'DEC', a.decdate, a.appdate) <= p_to)
     AND (p_aidtype  IS NULL OR a.aidtype  = p_aidtype)
     AND (p_brgycode IS NULL OR a.brgycode = p_brgycode)
     AND (p_statcode IS NULL OR a.statcode = p_statcode)
   ORDER BY a.appdate DESC, a.app_no;
END$$


-- Report 3: one row per application-time barangay + stream + current state.
-- Only the applications table is counted, so allocations and releases can never
-- multiply the numbers.
  
CREATE PROCEDURE sp_report3_applications_by_locality(
    IN p_from DATE, IN p_to DATE, IN p_brgycode VARCHAR(12), IN p_aidtype VARCHAR(20),
    IN p_statcode VARCHAR(3), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum application count must be a whole number of 0 or more.';
  END IF;
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_statcode = NULLIF(TRIM(p_statcode), '');
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT a.brgycode, b.brgyname, a.aidtype, s.statname,
         COUNT(*)                AS application_count,
         COUNT(DISTINCT a.hh_no) AS household_count
    FROM applications a
    JOIN barangays b ON b.brgycode = a.brgycode
    JOIN appstats  s ON s.statcode = a.statcode
   WHERE a.appdate >= p_from AND a.appdate <= p_to
     AND (p_brgycode IS NULL OR a.brgycode = p_brgycode)
     AND (p_aidtype  IS NULL OR a.aidtype  = p_aidtype)
     AND (p_statcode IS NULL OR a.statcode = p_statcode)
   GROUP BY a.brgycode, b.brgyname, a.aidtype, s.statname
  HAVING COUNT(*) >= p_min_count
   ORDER BY application_count DESC, a.brgycode, CAST(a.aidtype AS CHAR), s.statname;
END$$





-- MEMBER 4 PROCEDURES ---------------------------------------
-- Release procedures
--   Create  sp_release_check_app       (approved application the release belongs to)
--           sp_release_create_cash
--           sp_release_create_inkind
--   Read    sp_release_read
--   Update  sp_release_correct
--   Delete  sp_release_delete_erroneous
--   Search  sp_release_search
--   Lists   sp_release_applications    (approved applications eligible for a release)
--           sp_release_paymodes        (active payment methods)
--           sp_release_purposes        (active purposes)
--           sp_release_items           (item catalog for in-kind)
-- Report 4  sp_report4_cash_releases
--
-- Extra release triggers (update protection for the detail tables)

CREATE TRIGGER trg_cashreleases_bu BEFORE UPDATE ON cashreleases FOR EACH ROW
BEGIN
  IF NEW.rel_no <> OLD.rel_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_inkindreleases_bu BEFORE UPDATE ON inkindreleases FOR EACH ROW
BEGIN
  IF NEW.rel_no <> OLD.rel_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release reference cannot be changed.';
  END IF;
  IF NEW.itemcode <> OLD.itemcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The item on a saved in-kind release cannot be changed. Delete the erroneous entry and record a new one.';
  END IF;
END$$


CREATE PROCEDURE sp_release_check_app(IN p_app_no VARCHAR(20))
BEGIN
  DECLARE v_stat VARCHAR(3);
  SELECT statcode INTO v_stat FROM applications WHERE app_no = p_app_no;
  IF v_stat IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That application reference does not exist.';
  END IF;
  IF v_stat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved application can receive a release.';
  END IF;
END$$


CREATE PROCEDURE sp_release_create_cash(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_reldate DATE,
    IN p_purpcode VARCHAR(3), IN p_amount DECIMAL(12,2), IN p_modecode VARCHAR(3),
    IN p_payref VARCHAR(60), IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM releases WHERE rel_no = TRIM(p_rel_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That release reference already exists.';
  END IF;
  CALL sp_release_check_app(p_app_no);

  INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks)
  VALUES (TRIM(p_rel_no), p_app_no, p_reldate, p_purpcode, 'Cash', p_remarks);

  INSERT INTO cashreleases (rel_no, amount, modecode, payref)
  VALUES (TRIM(p_rel_no), p_amount, p_modecode, TRIM(p_payref));

  COMMIT;
END$$


CREATE PROCEDURE sp_release_create_inkind(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_reldate DATE,
    IN p_purpcode VARCHAR(3), IN p_itemcode VARCHAR(16), IN p_qty DECIMAL(10,2),
    IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM releases WHERE rel_no = TRIM(p_rel_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That release reference already exists.';
  END IF;
  CALL sp_release_check_app(p_app_no);
  IF NOT EXISTS (SELECT 1 FROM items WHERE itemcode = p_itemcode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized item from the catalog.';
  END IF;

  -- one row per item category; a multi-item distribution gets several
  -- release references, not one combined quantity
  INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks)
  VALUES (TRIM(p_rel_no), p_app_no, p_reldate, p_purpcode, 'InKind', p_remarks);

  INSERT INTO inkindreleases (rel_no, itemcode, qty)
  VALUES (TRIM(p_rel_no), p_itemcode, p_qty);

  COMMIT;
END$$


CREATE PROCEDURE sp_release_read(IN p_rel_no VARCHAR(24))
BEGIN
  SELECT r.rel_no, r.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         r.reldate, r.purpcode, p.purpname, r.reltype, r.remarks
    FROM releases r
    JOIN applications ap ON ap.app_no   = r.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN purposes     p  ON p.purpcode  = r.purpcode
   WHERE r.rel_no = p_rel_no;

  -- cash details, when this is a Cash release
  SELECT cr.amount, cr.modecode, pm.modename, cr.payref
    FROM cashreleases cr
    JOIN paymodes pm ON pm.modecode = cr.modecode
   WHERE cr.rel_no = p_rel_no;

  -- item details, when this is an InKind release
  SELECT ik.itemcode, i.itemname, ik.qty, i.measure
    FROM inkindreleases ik
    JOIN items i ON i.itemcode = ik.itemcode
   WHERE ik.rel_no = p_rel_no;
END$$


CREATE PROCEDURE sp_release_correct(
    IN p_rel_no VARCHAR(24),
    -- permitted corrections: release date, purpose, remarks, and the
    -- applicable cash or item details; identity and form never change
    IN p_new_reldate DATE, IN p_new_purpcode VARCHAR(3), IN p_new_remarks VARCHAR(500),
    IN p_new_amount DECIMAL(12,2), IN p_new_modecode VARCHAR(3), IN p_new_payref VARCHAR(60),
    IN p_new_qty DECIMAL(10,2),
    -- the values the form loaded with sp_release_read
    IN p_old_reldate DATE, IN p_old_purpcode VARCHAR(3),
    IN p_old_remarks VARCHAR(500),
    IN p_old_amount DECIMAL(12,2), IN p_old_modecode VARCHAR(3), IN p_old_payref VARCHAR(60),
    IN p_old_qty DECIMAL(10,2))
BEGIN
  DECLARE v_type   VARCHAR(10);
  DECLARE v_same   INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  SELECT reltype INTO v_type FROM releases WHERE rel_no = p_rel_no FOR UPDATE;
  IF v_type IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This release no longer exists.';
  END IF;

  -- stale-save check: the row must still have the values the form loaded
  SELECT COUNT(*) INTO v_same
    FROM releases
   WHERE rel_no = p_rel_no
     AND reldate  <=> p_old_reldate
     AND purpcode <=> p_old_purpcode
     AND CAST(remarks AS BINARY) <=> CAST(p_old_remarks AS BINARY);
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this release after you opened it. Reload it and try again.';
  END IF;

  UPDATE releases
     SET reldate = p_new_reldate, purpcode = p_new_purpcode,
         remarks = p_new_remarks
   WHERE rel_no = p_rel_no;

  IF v_type = 'Cash' THEN
    UPDATE cashreleases
       SET amount = p_new_amount, modecode = p_new_modecode, payref = TRIM(p_new_payref)
     WHERE rel_no = p_rel_no
       AND amount   <=> p_old_amount
       AND modecode <=> p_old_modecode
       AND CAST(payref AS BINARY) <=> CAST(p_old_payref AS BINARY);
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The cash details were changed after you opened this release. Reload it and try again.';
    END IF;
  ELSE
    UPDATE inkindreleases
       SET qty = p_new_qty
     WHERE rel_no = p_rel_no
       AND qty <=> p_old_qty;
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The item details were changed after you opened this release. Reload it and try again.';
    END IF;
  END IF;

  COMMIT;
END$$


CREATE PROCEDURE sp_release_delete_erroneous(IN p_rel_no VARCHAR(24), IN p_confirm_erroneous BOOLEAN)
BEGIN
  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this entry did not represent a valid completed distribution.';
  END IF;
  DELETE FROM releases WHERE rel_no = p_rel_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This release no longer exists.';
  END IF;
END$$


CREATE PROCEDURE sp_release_search(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16),
    IN p_from DATE, IN p_to DATE, IN p_purpcode VARCHAR(3), IN p_reltype VARCHAR(10),
    IN p_modecode VARCHAR(3), IN p_payref VARCHAR(60), IN p_itemcode VARCHAR(16))
BEGIN
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  IF p_reltype IS NOT NULL AND p_reltype NOT IN ('Cash','InKind') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The form must be Cash or InKind.';
  END IF;
  SELECT r.rel_no, r.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         r.reldate, p.purpname,
         r.reltype,
         CASE WHEN r.reltype = 'Cash'
              THEN CONCAT(FORMAT(cr.amount, 2), ' / ', pm.modename)
              ELSE CONCAT(ik.qty, ' ', i.measure, ' / ', i.itemname)
         END AS details
    FROM releases r
    JOIN applications ap ON ap.app_no   = r.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN purposes     p  ON p.purpcode  = r.purpcode
    LEFT JOIN cashreleases   cr ON cr.rel_no   = r.rel_no
    LEFT JOIN paymodes       pm ON pm.modecode = cr.modecode
    LEFT JOIN inkindreleases ik ON ik.rel_no   = r.rel_no
    LEFT JOIN items          i  ON i.itemcode  = ik.itemcode
   WHERE (p_rel_no   IS NULL OR r.rel_no LIKE CONCAT('%', p_rel_no, '%'))
     AND (p_app_no   IS NULL OR r.app_no = p_app_no)
     AND (p_hh_no    IS NULL OR ap.hh_no = p_hh_no)
     AND (p_from     IS NULL OR r.reldate >= p_from)
     AND (p_to       IS NULL OR r.reldate <= p_to)
     AND (p_purpcode IS NULL OR r.purpcode = p_purpcode)
     AND (p_reltype  IS NULL OR r.reltype  = p_reltype)
     AND (p_modecode IS NULL OR cr.modecode = p_modecode)
     AND (p_payref   IS NULL OR cr.payref LIKE CONCAT('%', p_payref, '%'))
     AND (p_itemcode IS NULL OR ik.itemcode = p_itemcode)
   ORDER BY r.reldate DESC, r.rel_no;
END$$


CREATE PROCEDURE sp_release_applications(IN p_keyword VARCHAR(200))
BEGIN
  -- approved applications that can receive a release
  SELECT ap.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         ap.aidtype, ap.decdate, s.statname
    FROM applications ap
    JOIN households hh ON hh.hh_no = ap.hh_no
    JOIN appstats   s  ON s.statcode = ap.statcode
   WHERE ap.statcode = 'APR'
     AND (p_keyword IS NULL OR LOCATE(p_keyword, ap.app_no) > 0
          OR LOCATE(p_keyword, hh.rep_last) > 0 OR LOCATE(p_keyword, hh.rep_frst) > 0)
   ORDER BY ap.decdate DESC, ap.app_no;
END$$

CREATE PROCEDURE sp_release_purposes()
BEGIN
  SELECT purpcode, purpname FROM purposes WHERE active = 1 ORDER BY purpname;
END$$

CREATE PROCEDURE sp_release_paymodes()
BEGIN
  SELECT modecode, modename FROM paymodes WHERE active = 1 ORDER BY modename;
END$$

CREATE PROCEDURE sp_release_items(IN p_keyword VARCHAR(120))
BEGIN
  SELECT itemcode, itemname, measure
    FROM items
   WHERE p_keyword IS NULL OR LOCATE(p_keyword, itemname) > 0
   ORDER BY itemname;
END$$


CREATE PROCEDURE sp_report4_cash_releases(
    IN p_from DATE, IN p_to DATE, IN p_aidtype VARCHAR(20), IN p_purpcode VARCHAR(3),
    IN p_modecode VARCHAR(3), IN p_brgycode VARCHAR(12), IN p_min_total DECIMAL(14,2))
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both release dates, with the first no later than the last.';
  END IF;
  IF p_min_total IS NULL OR p_min_total < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum total pesos must be 0 or more.';
  END IF;
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_purpcode = NULLIF(TRIM(p_purpcode), '');
  SET p_modecode = NULLIF(TRIM(p_modecode), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  IF p_aidtype IS NOT NULL AND p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  -- first result set: the report header every screen must display
  -- (title, member owner, inclusive dates, date basis, selected filters, minimum)
  SELECT 'Report 4: Recorded Cash Releases by Assistance Stream, Purpose, and Method'
                                       AS title,
         'Member 4'                    AS member_owner,
         p_from                        AS date_from,
         p_to                          AS date_to,
         'Actual release date'         AS date_basis,
         COALESCE(p_aidtype,  'All streams')    AS filter_stream,
         COALESCE(p_purpcode, 'All purposes')   AS filter_purpose,
         COALESCE(p_modecode, 'All methods')    AS filter_method,
         COALESCE(p_brgycode, 'All barangays')  AS filter_brgy,
         p_min_total                   AS applicable_minimum_pesos;

  -- cash entries only; in-kind rows are excluded, not counted as zero value.
  -- no allocation join: each release contributes its amount exactly once.
  SELECT ap.aidtype                    AS assistance_stream,
         r.purpcode, p.purpname,
         cr.modecode, pm.modename      AS payment_method,
         COUNT(r.rel_no)               AS cash_release_count,
         COUNT(DISTINCT r.app_no)      AS distinct_applications,
         COUNT(DISTINCT ap.hh_no)      AS distinct_households,
         SUM(cr.amount)                AS total_released_pesos
    FROM releases r
    JOIN cashreleases cr ON cr.rel_no  = r.rel_no
    JOIN applications ap ON ap.app_no  = r.app_no
    JOIN purposes     p  ON p.purpcode = r.purpcode
    JOIN paymodes     pm ON pm.modecode = cr.modecode
   WHERE r.reltype = 'Cash'
     AND r.reldate >= p_from AND r.reldate <= p_to
     AND (p_aidtype  IS NULL OR ap.aidtype  = p_aidtype)
     AND (p_purpcode IS NULL OR r.purpcode = p_purpcode)
     AND (p_modecode IS NULL OR cr.modecode = p_modecode)
     AND (p_brgycode IS NULL OR ap.brgycode = p_brgycode)
   GROUP BY ap.aidtype, r.purpcode, p.purpname, cr.modecode, pm.modename
  HAVING SUM(cr.amount) >= p_min_total
   ORDER BY total_released_pesos DESC, ap.aidtype, r.purpcode, cr.modecode;
END$$




DELIMITER ;

-- Staff can view, add, update records, and run the procedures.
-- Only supervisors can delete records.
-- Create users with:
--   CREATE USER 'name'@'localhost' IDENTIFIED BY '...';
--   GRANT g12_staff TO 'name'@'localhost';
--   SET DEFAULT ROLE ALL TO 'name'@'localhost';


DROP ROLE IF EXISTS g12_staff, g12_supervisor;
CREATE ROLE g12_staff, g12_supervisor;

GRANT SELECT, INSERT, UPDATE ON G12_houseaid.* TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_eligible_apps TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_eligible_units TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_reserve TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_movein TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_end TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_cancel TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_correct TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report2_unit_allocation_activity TO g12_staff;

-- MEMBER 1: add GRANT EXECUTE lines for your procedures here (not delete)
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_matches TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report1_household_participation TO g12_staff;

-- MEMBER 3: add GRANT EXECUTE lines for your procedures here (not delete)
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_decide TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report3_applications_by_locality TO g12_staff;


-- MEMBER 4: add GRANT EXECUTE lines for your procedures here (not delete)
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_check_app TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_applications TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_purposes TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_paymodes TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_items TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_create_cash TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_create_inkind TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_correct TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report4_cash_releases TO g12_staff;

GRANT g12_staff TO g12_supervisor;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_delete TO g12_supervisor;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_delete_erroneous TO g12_supervisor;
-- MEMBERS 1, 3, 4: add your delete procedures here, granted to g12_supervisor only
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_delete TO g12_supervisor;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_delete TO g12_supervisor;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_delete_erroneous TO g12_supervisor;