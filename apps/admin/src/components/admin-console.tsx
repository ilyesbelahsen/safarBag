'use client';

import { FormEvent, useEffect, useState } from 'react';

type Section =
  | 'identity'
  | 'reports'
  | 'review-reports'
  | 'disputes'
  | 'suspensions'
  | 'audit';
type JsonObject = Record<string, unknown>;

const SECTIONS: Array<{ id: Section; label: string }> = [
  { id: 'identity', label: 'Identité' },
  { id: 'reports', label: 'Signalements' },
  { id: 'review-reports', label: 'Signalements d’avis' },
  { id: 'disputes', label: 'Litiges' },
  { id: 'suspensions', label: 'Suspensions' },
  { id: 'audit', label: 'Journal des actions' },
];

function isObject(value: unknown): value is JsonObject {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function stringValue(item: JsonObject, ...keys: string[]): string | null {
  for (const key of keys) {
    const value = item[key];
    if (typeof value === 'string' && value.length > 0) return value;
  }
  return null;
}

function displayName(section: Section, item: JsonObject): string {
  if (section === 'identity' || section === 'suspensions') {
    return (
      stringValue(item, 'email', 'name') ??
      stringValue(item, 'id') ??
      'Compte sans identifiant'
    );
  }
  if (section === 'reports') {
    return `${stringValue(item, 'reason') ?? 'Signalement'} · ${stringValue(item, 'id') ?? ''}`;
  }
  if (section === 'review-reports') {
    const review = isObject(item.review) ? item.review : {};
    const rating =
      typeof review.rating === 'number' ? `${review.rating}/5` : 'Avis';
    return `${rating} ★ · ${stringValue(item, 'reason') ?? ''}`;
  }
  if (section === 'disputes') {
    const booking = isObject(item.booking) ? item.booking : {};
    const trip = isObject(booking.trip) ? booking.trip : {};
    return `${stringValue(trip, 'originCity') ?? 'Départ'} → ${stringValue(trip, 'destinationCity') ?? 'Arrivée'}`;
  }
  return `${stringValue(item, 'action') ?? 'Action'} · ${stringValue(item, 'actorLabel') ?? ''}`;
}

function itemId(section: Section, item: JsonObject): string | null {
  const key = section === 'disputes' ? 'bookingId' : 'id';
  return stringValue(item, key);
}

function detailPath(section: Section, item: JsonObject): string | null {
  if (section === 'audit') return null;
  const id = itemId(section, item);
  if (!id) return null;
  return section === 'identity'
    ? `identity/${encodeURIComponent(id)}`
    : section === 'reports'
      ? `reports/${encodeURIComponent(id)}`
      : section === 'review-reports'
        ? `review-reports/${encodeURIComponent(id)}`
        : section === 'disputes'
          ? `disputes/${encodeURIComponent(id)}`
          : `suspensions/${encodeURIComponent(id)}`;
}

async function requestJson(
  path: string,
  options: RequestInit = {},
): Promise<unknown> {
  const headers = new Headers(options.headers);
  if (options.method && options.method !== 'GET') {
    const csrf = document.cookie
      .split('; ')
      .find((cookie) => cookie.startsWith('safarbag_admin_csrf='))
      ?.split('=')
      .slice(1)
      .join('=');
    if (csrf) headers.set('x-csrf-token', decodeURIComponent(csrf));
  }
  const response = await fetch(path, {
    ...options,
    headers,
    credentials: 'same-origin',
    cache: 'no-store',
  });
  const body: unknown = await response.json().catch(() => null);
  if (!response.ok) {
    const message =
      isObject(body) && typeof body.message === 'string'
        ? body.message
        : 'La requête a échoué.';
    throw new Error(message);
  }
  return body;
}

export function AdminConsole() {
  const [user, setUser] = useState<JsonObject | null>(null);
  const [section, setSection] = useState<Section>('identity');
  const [items, setItems] = useState<JsonObject[]>([]);
  const [selected, setSelected] = useState<JsonObject | null>(null);
  const [detail, setDetail] = useState<unknown>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [accountSearch, setAccountSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [refresh, setRefresh] = useState(0);

  useEffect(() => {
    let active = true;
    void requestJson('/api/admin/session')
      .then((value) => {
        if (active && isObject(value)) setUser(value);
      })
      .catch((cause: unknown) => {
        if (active) {
          setUser(null);
          if (!(cause instanceof Error) || cause.message !== 'Session absente.') {
            setError(
              cause instanceof Error
                ? cause.message
                : 'Impossible de vérifier la session auprès de l’API.',
            );
          }
        }
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    if (!user) return;
    let active = true;
    setLoading(true);
    setError(null);
    setSelected(null);
    setDetail(null);
    const search = accountSearch.trim();
    const suffix =
      section === 'suspensions'
        ? `?state=${search ? 'ACTIVE' : 'SUSPENDED'}${search ? `&email=${encodeURIComponent(search)}` : ''}`
        : '';
    void requestJson(`/api/admin/proxy/${section}${suffix}`)
      .then((value) => {
        if (!Array.isArray(value)) throw new Error('Réponse de liste invalide.');
        if (active) setItems(value.filter(isObject));
      })
      .catch((cause: unknown) => {
        if (active) {
          setItems([]);
          setError(cause instanceof Error ? cause.message : 'Erreur de chargement.');
        }
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [user, section, refresh, accountSearch]);

  useEffect(() => {
    if (!user || !selected) return;
    const path = detailPath(section, selected);
    if (!path) {
      setDetail(selected);
      return;
    }
    let active = true;
    setDetail(null);
    void requestJson(`/api/admin/proxy/${path}`)
      .then((value) => {
        if (active) setDetail(value);
      })
      .catch((cause: unknown) => {
        if (active) {
          setError(cause instanceof Error ? cause.message : 'Erreur de chargement.');
        }
      });
    return () => {
      active = false;
    };
  }, [user, section, selected]);

  async function signIn(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setLoading(true);
    setError(null);
    try {
      const result = await requestJson('/api/admin/session', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ email, password }),
      });
      if (!isObject(result) || !isObject(result.user)) {
        throw new Error('Réponse de connexion invalide.');
      }
      setUser(result.user);
      setPassword('');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'Connexion impossible.');
    } finally {
      setLoading(false);
    }
  }

  async function signOut() {
    try {
      await requestJson('/api/admin/session', { method: 'DELETE' });
      setUser(null);
      setItems([]);
      setSelected(null);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'Déconnexion impossible.');
    }
  }

  async function performAction(action: string) {
    if (!selected) return;
    const id = itemId(section, selected);
    if (!id) return;
    let path: string;
    let method = 'POST';
    let body: JsonObject | undefined;
    let question: string;

    if (section === 'identity' && action === 'verify') {
      path = `identity/${encodeURIComponent(id)}/verify`;
      question = 'Confirmer la vérification de cette identité ?';
    } else if (section === 'identity' && action === 'reject') {
      const reason = window.prompt('Motif obligatoire du refus :')?.trim();
      if (!reason) return;
      path = `identity/${encodeURIComponent(id)}/reject`;
      body = { reason };
      question = 'Confirmer le refus de cette demande ?';
    } else if (section === 'reports') {
      const note = window.prompt('Note interne obligatoire :')?.trim();
      if (!note) return;
      path = `reports/${encodeURIComponent(id)}/resolve`;
      body = {
        resolution: action === 'reject' ? 'REJECTED' : 'TREATED',
        note,
      };
      question = action === 'reject'
        ? 'Confirmer le rejet du signalement ?'
        : 'Confirmer le traitement du signalement ?';
    } else if (section === 'review-reports') {
      const note = window.prompt('Motif obligatoire de la décision :')?.trim();
      if (!note) return;
      path = `review-reports/${encodeURIComponent(id)}/resolve`;
      body = {
        resolution: action === 'remove' ? 'REMOVED' : 'REJECTED',
        note,
      };
      question = action === 'remove'
        ? 'Retirer définitivement cet avis ?'
        : 'Rejeter ce signalement ?';
    } else if (section === 'disputes') {
      const note = window.prompt('Note obligatoire de décision définitive :')?.trim();
      if (!note) return;
      path = `disputes/${encodeURIComponent(id)}/close`;
      body = {
        outcome: action === 'deliver' ? 'DELIVERED' : 'CANCELLED',
        note,
      };
      question = action === 'deliver'
        ? 'Clore définitivement ce litige comme livré ?'
        : 'Clore définitivement ce litige comme annulé ?';
    } else if (section === 'suspensions') {
      const isSuspended = selected.suspendedAt !== null;
      if (isSuspended) {
        path = `suspensions/${encodeURIComponent(id)}`;
        method = 'DELETE';
        question = 'Réactiver ce compte ?';
      } else {
        const reason = window.prompt('Motif obligatoire de suspension :')?.trim();
        if (!reason) return;
        path = `suspensions/${encodeURIComponent(id)}`;
        body = { reason };
        question = 'Suspendre ce compte et révoquer ses sessions ?';
      }
    } else {
      return;
    }

    if (!window.confirm(question)) return;
    setError(null);
    try {
      await requestJson(`/api/admin/proxy/${path}`, {
        method,
        headers: body ? { 'content-type': 'application/json' } : undefined,
        body: body ? JSON.stringify(body) : undefined,
      });
      setSelected(null);
      setRefresh((value) => value + 1);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'Action impossible.');
    }
  }

  if (loading && !user) {
    return <main className="page"><p className="muted">Vérification de la session…</p></main>;
  }

  if (!user) {
    return (
      <main className="page login-page">
        <section className="panel login-panel">
          <div className="brand-mark">S</div>
          <p className="eyebrow">SafarBag</p>
          <h1>Administration</h1>
          <p className="muted">Connectez-vous avec votre compte administrateur.</p>
          <form onSubmit={signIn} className="form">
            <label>
              E-mail
              <input
                autoComplete="username"
                type="email"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                required
              />
            </label>
            <label>
              Mot de passe
              <input
                autoComplete="current-password"
                type="password"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                required
              />
            </label>
            {error && <p className="error" role="alert">{error}</p>}
            <button className="primary" disabled={loading} type="submit">
              {loading ? 'Connexion…' : 'Se connecter'}
            </button>
          </form>
        </section>
      </main>
    );
  }

  return (
    <main className="page">
      <header className="topbar">
        <div>
          <p className="eyebrow">SafarBag</p>
          <h1>Administration</h1>
        </div>
        <div className="account">
          <span>{stringValue(user, 'email') ?? 'Administrateur'}</span>
          <button className="secondary" onClick={() => void signOut()}>Déconnexion</button>
        </div>
      </header>

      <nav className="tabs" aria-label="Dossiers d’administration">
        {SECTIONS.map((entry) => (
          <button
            aria-current={section === entry.id ? 'page' : undefined}
            className={section === entry.id ? 'tab active' : 'tab'}
            key={entry.id}
            onClick={() => setSection(entry.id)}
          >
            {entry.label}
          </button>
        ))}
      </nav>

      {section === 'suspensions' && (
        <div className="search-row">
          <label htmlFor="account-search">Rechercher un compte actif par e-mail</label>
          <input
            id="account-search"
            value={accountSearch}
            onChange={(event) => setAccountSearch(event.target.value)}
            placeholder="E-mail ou fragment d’e-mail"
          />
        </div>
      )}

      {error && <p className="error banner" role="alert">{error}</p>}
      <div className="workspace">
        <section className="panel list-panel" aria-label="Liste des dossiers">
          <div className="panel-heading">
            <h2>{SECTIONS.find((entry) => entry.id === section)?.label}</h2>
            <button className="secondary" onClick={() => setRefresh((value) => value + 1)}>
              Actualiser
            </button>
          </div>
          {loading ? (
            <p className="muted">Chargement…</p>
          ) : items.length === 0 ? (
            <p className="muted">Aucun dossier à afficher.</p>
          ) : (
            <ul className="record-list">
              {items.map((item, index) => {
                const key = itemId(section, item) ?? `${section}-${index}`;
                return (
                  <li key={key}>
                    <button
                      className={selected === item ? 'record selected' : 'record'}
                      onClick={() => setSelected(item)}
                    >
                      <strong>{displayName(section, item)}</strong>
                      <span>{stringValue(item, 'identityStatus', 'resolution', 'status', 'action') ?? ''}</span>
                    </button>
                  </li>
                );
              })}
            </ul>
          )}
        </section>

        <section className="panel detail-panel" aria-label="Détail du dossier">
          <div className="panel-heading">
            <h2>Détail</h2>
          </div>
          {!selected ? (
            <p className="muted">Sélectionnez un dossier pour consulter son détail.</p>
          ) : detail === null ? (
            <p className="muted">Chargement du détail…</p>
          ) : (
            <>
              <pre className="detail">{JSON.stringify(detail, null, 2)}</pre>
              <div className="actions">
                {section === 'identity' && selected.identityStatus === 'PENDING' && (
                  <>
                    <button className="primary" onClick={() => void performAction('verify')}>Vérifier</button>
                    <button className="danger" onClick={() => void performAction('reject')}>Refuser</button>
                  </>
                )}
                {section === 'reports' && selected.handledAt === null && (
                  <>
                    <button className="primary" onClick={() => void performAction('treat')}>Marquer traité</button>
                    <button className="danger" onClick={() => void performAction('reject')}>Rejeter</button>
                  </>
                )}
                {section === 'review-reports' && selected.handledAt === null && (
                  <>
                    <button className="primary" onClick={() => void performAction('remove')}>Retirer l’avis</button>
                    <button className="danger" onClick={() => void performAction('reject')}>Rejeter le signalement</button>
                  </>
                )}
                {section === 'disputes' && isObject(selected.booking) && (
                  <>
                    <button className="primary" onClick={() => void performAction('deliver')}>Clore comme livrée</button>
                    <button className="danger" onClick={() => void performAction('cancel')}>Clore comme annulée</button>
                  </>
                )}
                {section === 'suspensions' && (
                  selected.suspendedAt !== null
                    ? <button className="primary" onClick={() => void performAction('reinstate')}>Réactiver le compte</button>
                    : <button className="danger" onClick={() => void performAction('suspend')}>Suspendre le compte</button>
                )}
              </div>
            </>
          )}
        </section>
      </div>
      <footer>Les actions sont journalisées. Les notes internes restent privées.</footer>
    </main>
  );
}
