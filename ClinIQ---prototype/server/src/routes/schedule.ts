import { Router } from 'express';
import { prisma } from '../db';

const router = Router();

router.get('/', async (req, res) => {
  const { from, to } = req.query as Record<string, string | undefined>;
  const schedule = await prisma.scheduleAssignment.findMany({
    where: { clinicId: res.locals.clinicId, ...(from || to ? { date: { gte: from ? new Date(from) : undefined, lte: to ? new Date(to) : undefined } } : {}) },
    include: { doctor: true },
    orderBy: [{ date: 'asc' }, { period: 'asc' }],
  });
  res.json(schedule);
});

// POST /api/schedule/bulk - ersätt schemat för ett datumintervall
// Body: { from: string, to: string, assignments: ScheduleAssignment[] }
router.post('/bulk', async (req, res) => {
  const { from, to, assignments } = req.body as {
    clinicId: string;
    from: string;
    to: string;
    assignments: Array<{
      date: string; period: 'FM' | 'EM'; shift: string; assignedDoctorId: string | null;
      aiExplanation: string; scoreSnapshot: number; isManual?: boolean; taskName?: string | null;
    }>;
  };

  try {
    const doctorIds = [...new Set(assignments.map(a => a.assignedDoctorId).filter((id): id is string => !!id && id !== 'N/A'))];
    if (doctorIds.length) {
      const clinicDoctors = await prisma.doctor.findMany({
        where: { clinicId: res.locals.clinicId, id: { in: doctorIds } },
        select: { id: true },
      });
      if (clinicDoctors.length !== doctorIds.length) {
        return res.status(400).json({ error: 'Schemat innehåller läkare från en annan vårdcentral.' });
      }
    }
    await prisma.$transaction([
      prisma.scheduleAssignment.deleteMany({ where: { clinicId: res.locals.clinicId, date: { gte: new Date(from), lte: new Date(to) } } }),
      prisma.scheduleAssignment.createMany({
        data: assignments.map(a => ({
          clinicId: res.locals.clinicId,
          date: new Date(a.date),
          period: a.period as any,
          shift: a.shift as any,
          assignedDoctorId: a.assignedDoctorId === 'N/A' ? null : a.assignedDoctorId,
          aiExplanation: a.aiExplanation,
          scoreSnapshot: a.scoreSnapshot,
          isManual: a.isManual ?? false,
          taskName: a.taskName ?? null,
        })),
      }),
    ]);
    res.status(204).send();
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte spara schemat', details: String(err) });
  }
});

router.patch('/:id', async (req, res) => {
  try {
    if (req.body.assignedDoctorId) {
      const doctor = await prisma.doctor.findFirst({
        where: { id: req.body.assignedDoctorId, clinicId: res.locals.clinicId },
      });
      if (!doctor) return res.status(400).json({ error: 'Läkaren tillhör inte den valda vårdcentralen.' });
    }
    const { clinicId: _bodyClinicId, ...data } = req.body;
    const result = await prisma.scheduleAssignment.updateMany({
      where: { id: req.params.id, clinicId: res.locals.clinicId },
      data: { ...data, isManual: true },
    });
    if (!result.count) return res.status(404).json({ error: 'Passet hittades inte' });
    const assignment = await prisma.scheduleAssignment.findFirst({ where: { id: req.params.id, clinicId: res.locals.clinicId } });
    res.json(assignment);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte uppdatera passet', details: String(err) });
  }
});

export default router;
