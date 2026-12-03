CREATE TABLE "Clinic" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Clinic_pkey" PRIMARY KEY ("id")
);

INSERT INTO "Clinic" ("id", "name") VALUES ('cliniq-default', 'Vårdcentral 1');

DROP INDEX "ScheduleAssignment_date_idx";
DROP INDEX "ScheduleAssignment_assignedDoctorId_date_idx";
DROP INDEX "DailyRequirement_date_key";

ALTER TABLE "Doctor" ADD COLUMN "clinicId" TEXT;
ALTER TABLE "LeaveRequest" ADD COLUMN "clinicId" TEXT;
ALTER TABLE "ScheduleAssignment" ADD COLUMN "clinicId" TEXT;
ALTER TABLE "DailyRequirement" ADD COLUMN "clinicId" TEXT;
ALTER TABLE "StaffingConfig" ADD COLUMN "clinicId" TEXT;
ALTER TABLE "StaffingConfig" ADD COLUMN "roomCount" INTEGER NOT NULL DEFAULT 12;
ALTER TABLE "StaffingConfig" ADD COLUMN "roomRequiredShifts" "ShiftType"[] NOT NULL
    DEFAULT ARRAY['MOTTAGNING'::"ShiftType", 'BVC'::"ShiftType", 'SABO'::"ShiftType", 'OM'::"ShiftType"];
ALTER TABLE "StaffingDeviation" ADD COLUMN "roomCount" INTEGER NOT NULL DEFAULT 12;
ALTER TABLE "RecurringTask" ADD COLUMN "shift" "ShiftType" NOT NULL DEFAULT 'ADMIN';

UPDATE "RecurringTask"
SET "shift" = CASE
    WHEN "name" LIKE '%BVC%' THEN 'BVC'::"ShiftType"
    WHEN "name" LIKE '%SÄBO%' OR "name" LIKE '%Vallon%' OR "name" LIKE '%Attendo%' THEN 'SABO'::"ShiftType"
    WHEN "name" LIKE '%OM%' OR "name" LIKE '%Ortoped%' THEN 'OM'::"ShiftType"
    WHEN "name" LIKE '%Mottagning%' THEN 'MOTTAGNING'::"ShiftType"
    ELSE 'ADMIN'::"ShiftType"
END;
ALTER TABLE "RecurringTask" ALTER COLUMN "shift" DROP DEFAULT;

UPDATE "Doctor" SET "clinicId" = 'cliniq-default';
UPDATE "LeaveRequest" SET "clinicId" = 'cliniq-default';
UPDATE "ScheduleAssignment" SET "clinicId" = 'cliniq-default';
UPDATE "DailyRequirement" SET "clinicId" = 'cliniq-default';
UPDATE "StaffingConfig" SET "clinicId" = 'cliniq-default';
ALTER TABLE "StaffingConfig" ALTER COLUMN "id" DROP DEFAULT;
ALTER TABLE "StaffingConfig" ALTER COLUMN "roomCount" DROP DEFAULT;
ALTER TABLE "StaffingConfig" ALTER COLUMN "roomRequiredShifts" DROP DEFAULT;
ALTER TABLE "StaffingDeviation" ALTER COLUMN "roomCount" DROP DEFAULT;

ALTER TABLE "Doctor" ALTER COLUMN "clinicId" SET NOT NULL;
ALTER TABLE "LeaveRequest" ALTER COLUMN "clinicId" SET NOT NULL;
ALTER TABLE "ScheduleAssignment" ALTER COLUMN "clinicId" SET NOT NULL;
ALTER TABLE "DailyRequirement" ALTER COLUMN "clinicId" SET NOT NULL;
ALTER TABLE "StaffingConfig" ALTER COLUMN "clinicId" SET NOT NULL;

CREATE UNIQUE INDEX "DailyRequirement_clinicId_date_key" ON "DailyRequirement"("clinicId", "date");
CREATE UNIQUE INDEX "StaffingConfig_clinicId_key" ON "StaffingConfig"("clinicId");
CREATE INDEX "Doctor_clinicId_name_idx" ON "Doctor"("clinicId", "name");
CREATE INDEX "ScheduleAssignment_clinicId_date_idx" ON "ScheduleAssignment"("clinicId", "date");
CREATE INDEX "ScheduleAssignment_clinicId_assignedDoctorId_date_idx" ON "ScheduleAssignment"("clinicId", "assignedDoctorId", "date");

ALTER TABLE "Doctor" ADD CONSTRAINT "Doctor_clinicId_fkey"
    FOREIGN KEY ("clinicId") REFERENCES "Clinic"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "LeaveRequest" ADD CONSTRAINT "LeaveRequest_clinicId_fkey"
    FOREIGN KEY ("clinicId") REFERENCES "Clinic"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ScheduleAssignment" ADD CONSTRAINT "ScheduleAssignment_clinicId_fkey"
    FOREIGN KEY ("clinicId") REFERENCES "Clinic"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "DailyRequirement" ADD CONSTRAINT "DailyRequirement_clinicId_fkey"
    FOREIGN KEY ("clinicId") REFERENCES "Clinic"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "StaffingConfig" ADD CONSTRAINT "StaffingConfig_clinicId_fkey"
    FOREIGN KEY ("clinicId") REFERENCES "Clinic"("id") ON DELETE CASCADE ON UPDATE CASCADE;
