export type AvailabilityDateDef = { id: number; date: string; amount: number; discount?: number; amountFinal: number };

type AvailabilityDef = { dates?: AvailabilityDateDef[] };

export default AvailabilityDef;
