-- CreateEnum
CREATE TYPE "DoctorRole" AS ENUM ('SPECIALIST', 'ST', 'AT');

-- CreateEnum
CREATE TYPE "UserRole" AS ENUM ('ADMIN', 'DOCTOR');

-- CreateEnum
CREATE TYPE "ShiftType" AS ENUM ('MOTTAGNING', 'JOUR', 'ADMIN', 'BVC', 'SABO', 'OM', 'STUDIES', 'LEDIG', 'SAKNAS', 'MEETING');

-- CreateEnum
CREATE TYPE "Period" AS ENUM ('FM', 'EM');

-- CreateEnum
CREATE TYPE "LeaveStatus" AS ENUM ('PENDING', 'APPROVED', 'DENIED');

-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "role" "UserRole" NOT NULL,
    "doctorId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "User_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Doctor" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "role" "DoctorRole" NOT NULL,
    "competence" "ShiftType"[],
    "baseSchedule" JSONB NOT NULL,
    "fte" INTEGER NOT NULL,
    "accumulatedFatigue" DOUBLE PRECISION NOT NULL DEFAULT 0,
    "daysSinceLastJour" INTEGER NOT NULL DEFAULT 14,
    "contractPercentage" INTEGER NOT NULL,
    "workingHoursDescription" TEXT NOT NULL,
    "defaultEndTime" TEXT NOT NULL,
    "preferences" TEXT[],
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Doctor_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "LeaveRequest" (
    "id" TEXT NOT NULL,
    "doctorId" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "status" "LeaveStatus" NOT NULL DEFAULT 'PENDING',
    "reason" TEXT NOT NULL,
    "isFullDay" BOOLEAN NOT NULL DEFAULT true,
    "startTime" TEXT,
    "endTime" TEXT,
    "aiRecommendation" "LeaveStatus",
    "aiReasoning" TEXT,
    "suggestedAlternatives" TEXT[],
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "LeaveRequest_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ScheduleAssignment" (
    "id" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "period" "Period" NOT NULL,
    "shift" "ShiftType" NOT NULL,
    "assignedDoctorId" TEXT,
    "aiExplanation" TEXT NOT NULL,
    "scoreSnapshot" DOUBLE PRECISION NOT NULL,
    "isManual" BOOLEAN NOT NULL DEFAULT false,
    "taskName" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ScheduleAssignment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "DailyRequirement" (
    "id" TEXT NOT NULL,
    "date" DATE NOT NULL,
    "minStaff" INTEGER NOT NULL,
    "requiredShifts" JSONB NOT NULL,

    CONSTRAINT "DailyRequirement_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StaffingConfig" (
    "id" TEXT NOT NULL DEFAULT 'singleton',
    "maxDoctors" INTEGER NOT NULL,
    "minTotalDaily" INTEGER NOT NULL,
    "minSpecDaily" INTEGER NOT NULL,
    "minTotalLate" INTEGER NOT NULL,
    "minSpecLate" INTEGER NOT NULL,
    "ownerMeetingIsActive" BOOLEAN NOT NULL,
    "ownerMeetingName" TEXT NOT NULL,
    "ownerMeetingRequiredRole" "DoctorRole" NOT NULL,
    "ownerMeetingRequiredCount" INTEGER NOT NULL,
    "ownerMeetingMonths" INTEGER[],
    "ownerMeetingDayOfWeek" INTEGER NOT NULL,
    "ownerMeetingTimeStart" TEXT NOT NULL,
    "ownerMeetingTimeEnd" TEXT NOT NULL,
    "ownerMeetingNotes" TEXT NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "StaffingConfig_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "RecurringTask" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "days" TEXT[],
    "notes" TEXT,
    "assignedDoctorId" TEXT,
    "backup1DoctorId" TEXT,
    "backup1Cancel" BOOLEAN NOT NULL DEFAULT false,
    "backup2DoctorId" TEXT,
    "backup2Cancel" BOOLEAN NOT NULL DEFAULT false,
    "staffingConfigId" TEXT NOT NULL,

    CONSTRAINT "RecurringTask_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "StaffingDeviation" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "startDate" DATE NOT NULL,
    "endDate" DATE NOT NULL,
    "maxDoctors" INTEGER NOT NULL,
    "minTotalDaily" INTEGER NOT NULL,
    "minSpecDaily" INTEGER NOT NULL,
    "minTotalLate" INTEGER NOT NULL,
    "minSpecLate" INTEGER NOT NULL,
    "staffingConfigId" TEXT NOT NULL,

    CONSTRAINT "StaffingDeviation_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "User_doctorId_key" ON "User"("doctorId");

-- CreateIndex
CREATE INDEX "LeaveRequest_doctorId_date_idx" ON "LeaveRequest"("doctorId", "date");

-- CreateIndex
CREATE INDEX "ScheduleAssignment_date_idx" ON "ScheduleAssignment"("date");

-- CreateIndex
CREATE INDEX "ScheduleAssignment_assignedDoctorId_date_idx" ON "ScheduleAssignment"("assignedDoctorId", "date");

-- CreateIndex
CREATE UNIQUE INDEX "DailyRequirement_date_key" ON "DailyRequirement"("date");

-- AddForeignKey
ALTER TABLE "User" ADD CONSTRAINT "User_doctorId_fkey" FOREIGN KEY ("doctorId") REFERENCES "Doctor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "LeaveRequest" ADD CONSTRAINT "LeaveRequest_doctorId_fkey" FOREIGN KEY ("doctorId") REFERENCES "Doctor"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ScheduleAssignment" ADD CONSTRAINT "ScheduleAssignment_assignedDoctorId_fkey" FOREIGN KEY ("assignedDoctorId") REFERENCES "Doctor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTask" ADD CONSTRAINT "RecurringTask_assignedDoctorId_fkey" FOREIGN KEY ("assignedDoctorId") REFERENCES "Doctor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTask" ADD CONSTRAINT "RecurringTask_backup1DoctorId_fkey" FOREIGN KEY ("backup1DoctorId") REFERENCES "Doctor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTask" ADD CONSTRAINT "RecurringTask_backup2DoctorId_fkey" FOREIGN KEY ("backup2DoctorId") REFERENCES "Doctor"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTask" ADD CONSTRAINT "RecurringTask_staffingConfigId_fkey" FOREIGN KEY ("staffingConfigId") REFERENCES "StaffingConfig"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StaffingDeviation" ADD CONSTRAINT "StaffingDeviation_staffingConfigId_fkey" FOREIGN KEY ("staffingConfigId") REFERENCES "StaffingConfig"("id") ON DELETE CASCADE ON UPDATE CASCADE;

