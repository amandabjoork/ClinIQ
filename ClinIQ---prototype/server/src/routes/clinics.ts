import { Router } from 'express';
import { prisma } from '../db';

const router = Router();

router.get('/', async (_req, res) => {
  const clinics = await prisma.clinic.findMany({ orderBy: { name: 'asc' } });
  res.json(clinics);
});

router.post('/', async (req, res) => {
  const name = typeof req.body.name === 'string' ? req.body.name.trim() : '';
  if (!name) return res.status(400).json({ error: 'Ange ett namn på vårdcentralen.' });

  try {
    const clinic = await prisma.clinic.create({ data: { name } });
    res.status(201).json(clinic);
  } catch (err) {
    res.status(400).json({ error: 'Kunde inte skapa vårdcentral', details: String(err) });
  }
});

export default router;
