import Link from "next/link";

export default function NotFound() {
  return (
    <main id="main" className="frame">
      <div className="title stack"><h1>Page not found</h1><p className="lead">There’s nothing at this address.</p><div className="actions"><Link className="btn fill" href="/">Go to TeXsuite</Link></div></div>
    </main>
  );
}
