import { Router } from 'express';
import { prisma } from '../db';

const router = Router();

async function taskDoctorsBelongToClinic(tasks: any[], clinicId: string): Promise<boolean> {
  const ids = [...new Set(tasks.flatMap(task => [
    task.assignedDoctorId, task.backup1DoctorId, task.backup2DoctorId,
  ]).filter((id): id is string => typeof id === 'string' && id !== 'UNASSIGNED' && id !== 'CANCEL'))];
  if (!ids.length) return true;
  const matches = await prisma.doctor.findMany({ where: { clinicId, id: { in: ids } }, select: { id: true } });
  return matches.length === ids.length;
}

router.get('/', async (_req, res) => {
  const config = await prisma.staffingConfig.findUnique({
    where: { clinicId: res.locals.clinicId },
    include: { recurringTasks: true, deviations: true },
  });
  if (!config) return res.status(404).json({ error: 'Ingen bemanningskonfiguration hittad.' });
  res.json(config);
});

router.put('/', async (req, res) => {
  const { recurringTasks = [], deviations = [], clinicId: _bodyClinicId, id: _ignored, ...base } = req.body;
  try {
    if (!await taskDoctorsBelongToClinic(recurringTasks, res.locals.clinicId)) {
      return res.status(400).json({ error: 'En återkommande uppgift hänvisar till en läkare från en annan vårdcentral.' });
    }
    const config = await prisma.$transaction(async tx => {
      const saved = await tx.staffingConfig.upsert({
        where: { clinicId: res.locals.clinicId },
        update: base,
        create: { ...base, clinicId: res.locals.clinicId },
      });

      await tx.recurringTask.deleteMany({ where: { staffingConfigId: saved.id } });
      if (recurringTasks.length) {
        await tx.recurringTask.createMany({
          data: recurringTasks.map((task: any) => ({ ...task, staffingConfigId: saved.id })),
        });
      }

      await tx.staffingDeviation.deleteMany({ where: { staffingConfigId: saved.id } });
      if (deviations.length) {
        await tx.staffingDeviation.createMany({
          data: deviations.map((deviation: any) => ({
            ...deviation,
            startDate: new Date(deviation.startDate),
            endDate: new Date(deviation.endDate),
            staffingConfigId: saved.id,
          })),
        });
      }

      return tx.staffingConfig.findUnique({
        where: { clinicId: res.locals.clinicId },
        include: { recurringTasks: true, deviations: true },
      });
    });
    res.json(config);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte spara konfigurationen', details: String(err) });
  }
});

router.post('/recurring-tasks', async (req, res) => {
  try {
    if (!await taskDoctorsBelongToClinic([req.body], res.locals.clinicId)) {
      return res.status(400).json({ error: 'Uppgiften hänvisar till en läkare från en annan vårdcentral.' });
    }
    const config = await prisma.staffingConfig.findUnique({ where: { clinicId: res.locals.clinicId } });
    if (!config) return res.status(404).json({ error: 'Bemanningskonfiguration saknas.' });
    const task = await prisma.recurringTask.create({ data: { ...req.body, staffingConfigId: config.id } });
    res.status(201).json(task);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte skapa återkommande uppgift', details: String(err) });
  }
});

router.put('/recurring-tasks/:id', async (req, res) => {
  try {
    if (!await taskDoctorsBelongToClinic([req.body], res.locals.clinicId)) {
      return res.status(400).json({ error: 'Uppgiften hänvisar till en läkare från en annan vårdcentral.' });
    }
    const task = await prisma.recurringTask.findFirst({
      where: { id: req.params.id, staffingConfig: { clinicId: res.locals.clinicId } },
    });
    if (!task) return res.status(404).json({ error: 'Uppgiften hittades inte' });
    const updated = await prisma.recurringTask.update({ where: { id: task.id }, data: req.body });
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte uppdatera uppgift', details: String(err) });
  }
});

router.delete('/recurring-tasks/:id', async (req, res) => {
  try {
    const result = await prisma.recurringTask.deleteMany({
      where: { id: req.params.id, staffingConfig: { clinicId: res.locals.clinicId } },
    });
    if (!result.count) return res.status(404).json({ error: 'Uppgiften hittades inte' });
    res.status(204).send();
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte ta bort uppgift', details: String(err) });
  }
});

router.post('/deviations', async (req, res) => {
  try {
    const config = await prisma.staffingConfig.findUnique({ where: { clinicId: res.locals.clinicId } });
    if (!config) return res.status(404).json({ error: 'Bemanningskonfiguration saknas.' });
    const deviation = await prisma.staffingDeviation.create({
      data: { ...req.body, startDate: new Date(req.body.startDate), endDate: new Date(req.body.endDate), staffingConfigId: config.id },
    });
    res.status(201).json(deviation);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte skapa avvikelse', details: String(err) });
  }
});

router.put('/deviations/:id', async (req, res) => {
  try {
    const deviation = await prisma.staffingDeviation.findFirst({
      where: { id: req.params.id, staffingConfig: { clinicId: res.locals.clinicId } },
    });
    if (!deviation) return res.status(404).json({ error: 'Avvikelsen hittades inte' });
    const { startDate, endDate, ...rest } = req.body;
    const updated = await prisma.staffingDeviation.update({
      where: { id: deviation.id },
      data: { ...rest, ...(startDate && { startDate: new Date(startDate) }), ...(endDate && { endDate: new Date(endDate) }) },
    });
    res.json(updated);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte uppdatera avvikelse', details: String(err) });
  }
});

router.delete('/deviations/:id', async (req, res) => {
  try {
    const result = await prisma.staffingDeviation.deleteMany({
      where: { id: req.params.id, staffingConfig: { clinicId: res.locals.clinicId } },
    });
    if (!result.count) return res.status(404).json({ error: 'Avvikelsen hittades inte' });
    res.status(204).send();
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte ta bort avvikelse', details: String(err) });
  }
});

export default router;
