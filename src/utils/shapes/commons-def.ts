import type * as Api from '@/utils/shapes/api-types';

export type QualificationDef = Api.QualificationResponse;

type CommonsDef = {
  countries: Api.CountryResponse[];
  regions: Api.RegionResponse[];
  languages: Api.LanguageResponse[];
  areaGroups: Api.AreaGroupResponse[];
  qualifications: QualificationDef[];
};

export default CommonsDef;
