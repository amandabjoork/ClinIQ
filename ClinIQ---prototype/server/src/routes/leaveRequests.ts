import { Router } from 'express';
import { prisma } from '../db';

const router = Router();

router.get('/', async (req, res) => {
  const { doctorId, status, from, to } = req.query as Record<string, string | undefined>;

  const leaveRequests = await prisma.leaveRequest.findMany({
    where: {
      clinicId: res.locals.clinicId,
      doctorId: doctorId || undefined,
      status: (status as any) || undefined,
      date: from || to ? { gte: from ? new Date(from) : undefined, lte: to ? new Date(to) : undefined } : undefined,
    },
    include: { doctor: true },
    orderBy: { date: 'asc' },
  });
  res.json(leaveRequests);
});

router.post('/', async (req, res) => {
  try {
    const doctor = await prisma.doctor.findFirst({ where: { id: req.body.doctorId, clinicId: res.locals.clinicId } });
    if (!doctor) return res.status(400).json({ error: 'Läkaren tillhör inte den valda vårdcentralen.' });
    const { clinicId: _bodyClinicId, ...data } = req.body;
    const leaveRequest = await prisma.leaveRequest.create({ data: { ...data, clinicId: res.locals.clinicId, date: new Date(req.body.date) } });
    res.status(201).json(leaveRequest);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte skapa ledighetsansökan', details: String(err) });
  }
});

router.patch('/:id/status', async (req, res) => {
  const { status } = req.body as { status: 'PENDING' | 'APPROVED' | 'DENIED' };
  if (!['PENDING', 'APPROVED', 'DENIED'].includes(status)) {
    return res.status(400).json({ error: 'Ogiltig status' });
  }
  try {
    const result = await prisma.leaveRequest.updateMany({ where: { id: req.params.id, clinicId: res.locals.clinicId }, data: { status } });
    if (!result.count) return res.status(404).json({ error: 'Ledighetsansökan hittades inte' });
    const leaveRequest = await prisma.leaveRequest.findFirst({ where: { id: req.params.id, clinicId: res.locals.clinicId } });
    res.json(leaveRequest);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte uppdatera status', details: String(err) });
  }
});

router.delete('/:id', async (req, res) => {
  try {
    const result = await prisma.leaveRequest.deleteMany({ where: { id: req.params.id, clinicId: res.locals.clinicId } });
    if (!result.count) return res.status(404).json({ error: 'Ledighetsansökan hittades inte' });
    res.status(204).send();
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte ta bort ansökan', details: String(err) });
  }
});

export default router;
