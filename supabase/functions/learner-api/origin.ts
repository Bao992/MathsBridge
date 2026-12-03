export function isAllowedOrigin(origin: string | null, appOrigin: string): boolean {
  return (
    !origin ||
    origin === appOrigin ||
    /^https:\/\/mathsbridge-[a-z0-9-]+-bao-kekana-s-projects\.vercel\.app$/.test(origin)
  );
}
