import { useState } from 'react';
import { CircleMarker, MapContainer, Popup, TileLayer } from 'react-leaflet';
import type { Report } from '../lib/api';
import { fmtDate, useApi } from '../lib/hooks';
import { Badge, ErrorBox, PageHeader } from '../components/ui';
import { categoryName, cityName, useLang } from '../lib/i18n';

const LIBYA_CENTER: [number, number] = [31.5, 16.5];
const COLORS = { lost: '#c2410c', found: '#0f766e' };

export default function MapPage() {
  const [status, setStatus] = useState('');
  const { data, error } = useApi<{ items: Report[] }>(`/admin/reports?limit=500${status ? `&status=${status}` : ''}`);
  const points = (data?.items ?? []).filter((r) => r.lat != null && r.lng != null);
  const { t, lang } = useLang();

  return (
    <>
      <PageHeader
        title={t('Map')}
        subtitle={t('{n} report(s) with a location', { n: points.length })}
        actions={
          <select className="input w-auto" value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="">{t('All statuses')}</option>
            <option value="pending">{t('Pending')}</option>
            <option value="approved">{t('Approved')}</option>
            <option value="matched">{t('Matched')}</option>
            <option value="returned">{t('Returned')}</option>
          </select>
        }
      />
      <ErrorBox error={error} />
      <div className="mb-2 flex gap-4 text-sm">
        <span className="flex items-center gap-1.5">
          <span className="inline-block h-3 w-3 rounded-full" style={{ background: COLORS.lost }} /> {t('Lost')}
        </span>
        <span className="flex items-center gap-1.5">
          <span className="inline-block h-3 w-3 rounded-full" style={{ background: COLORS.found }} /> {t('Found')}
        </span>
      </div>
      <div className="card h-[70vh] overflow-hidden" dir="ltr">
        <MapContainer center={LIBYA_CENTER} zoom={6} className="h-full w-full">
          <TileLayer
            attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
            url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
          />
          {points.map((r) => (
            <CircleMarker
              key={r.id}
              center={[r.lat!, r.lng!]}
              radius={8}
              pathOptions={{ color: '#ffffff', weight: 2, fillColor: COLORS[r.type], fillOpacity: 0.9 }}
            >
              <Popup>
                <div className="space-y-1" dir={lang === 'ar' ? 'rtl' : 'ltr'}>
                  <div className="font-semibold">{r.title}</div>
                  <div className="flex gap-1">
                    <Badge value={r.type} />
                    <Badge value={r.status} />
                  </div>
                  <div className="text-xs text-slate-600">
                    {categoryName(r.category)} · {fmtDate(r.event_date)} · {cityName(r.city)}
                  </div>
                  {r.photo_urls[0] && <img src={r.photo_urls[0]} alt="" className="mt-1 h-24 w-full rounded object-cover" />}
                </div>
              </Popup>
            </CircleMarker>
          ))}
        </MapContainer>
      </div>
    </>
  );
}
