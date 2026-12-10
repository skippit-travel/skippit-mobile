type PageDef<T> = {
  content: T[];
  page: { size: number; number: number; totalElements: number; totalPages: number };
};

export default PageDef;
