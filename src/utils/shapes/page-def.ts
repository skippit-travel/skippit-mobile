import type * as Api from '@/utils/shapes/api-types';

type PageDef<T> = { content: T[]; page: Api.PageMetadata };

export default PageDef;
