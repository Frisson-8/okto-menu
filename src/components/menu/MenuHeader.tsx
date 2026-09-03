type Props = { pubName: string };

export function MenuHeader({ pubName }: Props) {
  return (
    <header className="px-5 pt-7 pb-5">
      <h1 className="font-display font-extrabold uppercase text-3xl tracking-widish leading-none">
        {pubName}
        <span className="text-accent">.</span>
      </h1>
      <p className="mt-2 text-xs uppercase tracking-widest text-muted">Cenovnik</p>
    </header>
  );
}
