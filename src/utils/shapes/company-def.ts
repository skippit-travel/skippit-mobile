import type * as Api from '@/utils/shapes/api-types';

type Country = Api.CountryTeaserResponse;

type CompanyDef = Partial<Omit<Api.CompanyDetailsResponse, 'country'>> & { country?: Pick<Country, 'id'> & Partial<Country> };

export default CompanyDef;
