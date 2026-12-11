export type QualificationDef = { id: number; title: string; type: 'LICENCE' | 'GENERIC' };

type CommonsDef = {
  countries: { id: number; name: string }[];
  regions: { id: number; name: string }[];
  languages: { id: number; description: string }[];
  areaGroups: { id: number; code: string }[];
  qualifications: QualificationDef[];
};

export default CommonsDef;
