import React, { useState } from 'react';
import { apiClient, API_BASE_URL } from '../api/client';
import type {
  Category,
  PackagingConfig,
  Product,
  StorageLocation,
  UnitConversion,
  UnitOfMeasure,
  Warehouse,
} from '../api/types';
import {
  GlassCard,
  GlassConfirmModal,
  GlassDialog,
  StatusChip,
  formatScaled,
} from '../components/GlassUI';

function readFileAsBase64(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      const result = String(reader.result || '');
      const commaIdx = result.indexOf(',');
      resolve(commaIdx >= 0 ? result.slice(commaIdx + 1) : result);
    };
    reader.onerror = () => reject(new Error('Failed to read image file.'));
    reader.readAsDataURL(file);
  });
}

function resolveUploadPreviewUrl(imageUrl: string | null): string | null {
  if (!imageUrl) return null;
  if (/^https?:\/\//i.test(imageUrl)) return imageUrl;
  const origin = API_BASE_URL.replace(/\/api\/v1\/?$/, '');
  return `${origin}${imageUrl.startsWith('/') ? imageUrl : `/${imageUrl}`}`;
}

export function CatalogPage({
  products,
  categories,
  units,
  conversions,
  packaging,
  warehouses,
  locations,
  canWrite,
  onReload,
  onNotify,
}: {
  products: Product[];
  categories: Category[];
  units: UnitOfMeasure[];
  conversions: UnitConversion[];
  packaging: PackagingConfig[];
  warehouses: Warehouse[];
  locations: StorageLocation[];
  canWrite: boolean;
  onReload: () => Promise<void>;
  onNotify: (msg: string, isError?: boolean) => void;
}) {
  const [subTab, setSubTab] = useState<'products' | 'categories' | 'units' | 'warehouses'>('products');
  const [search, setSearch] = useState('');
  const [showProdModal, setShowProdModal] = useState(false);
  const [editingProduct, setEditingProduct] = useState<Product | null>(null);
  const [archiveTarget, setArchiveTarget] = useState<Product | null>(null);
  const [showCatModal, setShowCatModal] = useState(false);
  const [showWhModal, setShowWhModal] = useState(false);
  const [showLocModal, setShowLocModal] = useState(false);
  const [showPkgModal, setShowPkgModal] = useState(false);
  const [showBatchModal, setShowBatchModal] = useState(false);

  // Create Product form
  const [sku, setSku] = useState('');
  const [prodName, setProdName] = useState('');
  const [categoryId, setCategoryId] = useState(categories[0]?.id || '');
  const [baseUnitId, setBaseUnitId] = useState('uom_ea');
  const [barcode, setBarcode] = useState('');
  const [batchTracked, setBatchTracked] = useState(false);
  const [allowFractional, setAllowFractional] = useState(false);
  const [maxDecimalPlaces, setMaxDecimalPlaces] = useState(3);
  const [threshold, setThreshold] = useState('10');
  const [createImageUrl, setCreateImageUrl] = useState<string | null>(null);
  const [uploadingImage, setUploadingImage] = useState(false);

  // Edit Product form (FAUD-HIGH-05)
  const [editName, setEditName] = useState('');
  const [editCategoryId, setEditCategoryId] = useState('');
  const [editBarcode, setEditBarcode] = useState('');
  const [editThreshold, setEditThreshold] = useState('10');
  const [editAllowFractional, setEditAllowFractional] = useState(false);
  const [editMaxDecimals, setEditMaxDecimals] = useState(3);
  const [editImageUrl, setEditImageUrl] = useState<string | null>(null);

  // Category form
  const [catName, setCatName] = useState('');
  const [catDesc, setCatDesc] = useState('');

  // Warehouse / Location forms
  const [whCode, setWhCode] = useState('');
  const [whName, setWhName] = useState('');
  const [whAddr, setWhAddr] = useState('');
  const [locWhId, setLocWhId] = useState(warehouses[0]?.id || '');
  const [locCode, setLocCode] = useState('');
  const [locName, setLocName] = useState('');
  const [locLat, setLocLat] = useState('');
  const [locLng, setLocLng] = useState('');

  // Packaging form (D11)
  const [pkgProdId, setPkgProdId] = useState(products[0]?.id || '');
  const [pkgUnitId, setPkgUnitId] = useState('uom_box');
  const [pkgNum, setPkgNum] = useState('12');

  // Physical Batch form (FAUD-HIGH-05)
  const batchedProducts = products.filter((p) => p.batch_tracking_enabled === 1 && p.status === 'ACTIVE');
  const [batchProdId, setBatchProdId] = useState(batchedProducts[0]?.id || '');
  const [batchNumber, setBatchNumber] = useState('');
  const [batchMfgDate, setBatchMfgDate] = useState('');
  const [batchExpiryDate, setBatchExpiryDate] = useState('');

  const filteredProducts = products.filter(
    (p) =>
      p.name.toLowerCase().includes(search.toLowerCase()) ||
      p.sku.toLowerCase().includes(search.toLowerCase()),
  );

  function openEditProduct(p: Product) {
    setEditingProduct(p);
    setEditName(p.name);
    setEditCategoryId(p.category_id);
    setEditBarcode(p.barcode || '');
    setEditThreshold(formatScaled(p.low_stock_threshold_scaled));
    setEditAllowFractional(p.allow_fractional === 1);
    setEditMaxDecimals(p.max_decimal_places > 0 ? p.max_decimal_places : 3);
    setEditImageUrl(p.image_url);
  }

  async function handleImageFileSelected(
    file: File | undefined,
    onUploaded: (url: string) => void,
  ) {
    if (!file) return;
    setUploadingImage(true);
    try {
      const base64 = await readFileAsBase64(file);
      const res = await apiClient.uploadImageBase64(file.name, base64);
      onUploaded(res.file.url);
      onNotify(`Image uploaded (${res.file.mimeType}, ${res.file.byteSize} bytes).`);
    } catch (err) {
      onNotify((err as Error).message, true);
    } finally {
      setUploadingImage(false);
    }
  }

  async function handleCreateProduct(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', '/products', {
        sku,
        name: prodName,
        categoryId: categoryId || categories[0]?.id,
        baseUnitId,
        barcode: barcode || null,
        batchTrackingEnabled: batchTracked,
        allowFractional,
        maxDecimalPlaces: allowFractional ? maxDecimalPlaces : 0,
        lowStockThresholdScaled: Math.round(Number(threshold || 10) * 1_000_000),
        imageUrl: createImageUrl,
      });
      setShowProdModal(false);
      setSku('');
      setProdName('');
      setBarcode('');
      setCreateImageUrl(null);
      await onReload();
      onNotify('Product created successfully.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleUpdateProduct(e: React.FormEvent) {
    e.preventDefault();
    if (!editingProduct) return;
    try {
      await apiClient.request(
        'PATCH',
        `/products/${editingProduct.id}`,
        {
          name: editName,
          categoryId: editCategoryId,
          barcode: editBarcode || null,
          allowFractional: editAllowFractional,
          maxDecimalPlaces: editAllowFractional ? editMaxDecimals : 0,
          lowStockThresholdScaled: Math.round(Number(editThreshold || 0) * 1_000_000),
          imageUrl: editImageUrl,
        },
        { 'If-Match': String(editingProduct.version) },
      );
      setEditingProduct(null);
      await onReload();
      onNotify(`Updated product ${editingProduct.sku}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function toggleArchiveProduct(p: Product) {
    const nextStatus = p.status === 'ACTIVE' ? 'ARCHIVED' : 'ACTIVE';
    try {
      await apiClient.request('PATCH', `/products/${p.id}`, { status: nextStatus }, { 'If-Match': String(p.version) });
      setArchiveTarget(null);
      await onReload();
      onNotify(`Product ${p.sku} set to ${nextStatus}.`);
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateBatch(e: React.FormEvent) {
    e.preventDefault();
    try {
      const pid = batchProdId || batchedProducts[0]?.id;
      if (!pid) {
        onNotify('Select an active batch-tracked product first.', true);
        return;
      }
      await apiClient.request('POST', '/batches', {
        productId: pid,
        batchNumber: batchNumber.trim(),
        manufacturedDate: batchMfgDate || null,
        expiryDate: batchExpiryDate || null,
      });
      setShowBatchModal(false);
      setBatchNumber('');
      setBatchMfgDate('');
      setBatchExpiryDate('');
      await onReload();
      onNotify('Physical batch created successfully.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateCategory(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', '/categories', { name: catName, description: catDesc });
      setShowCatModal(false);
      setCatName('');
      setCatDesc('');
      await onReload();
      onNotify('Category created.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateWarehouse(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', '/warehouses', { code: whCode, name: whName, address: whAddr });
      setShowWhModal(false);
      setWhCode('');
      setWhName('');
      setWhAddr('');
      await onReload();
      onNotify('Warehouse created.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreateLocation(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', '/locations', {
        warehouseId: locWhId || warehouses[0]?.id,
        code: locCode,
        name: locName,
        latitude: locLat ? Number(locLat) : null,
        longitude: locLng ? Number(locLng) : null,
      });
      setShowLocModal(false);
      setLocCode('');
      setLocName('');
      await onReload();
      onNotify('Storage location created.');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  async function handleCreatePackaging(e: React.FormEvent) {
    e.preventDefault();
    try {
      await apiClient.request('POST', `/products/${pkgProdId || products[0]?.id}/packaging`, {
        packagingUnitId: pkgUnitId,
        conversionNumerator: Number(pkgNum),
        conversionDenominator: 1,
      });
      setShowPkgModal(false);
      await onReload();
      onNotify('Versioned packaging configuration saved (D11).');
    } catch (err) {
      onNotify((err as Error).message, true);
    }
  }

  const unitMap = new Map(units.map((u) => [u.id, u.code]));
  const catMap = new Map(categories.map((c) => [c.id, c.name]));

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
        {(['products', 'categories', 'units', 'warehouses'] as const).map((tab) => (
          <button
            key={tab}
            type="button"
            className={`glass-btn ${subTab === tab ? 'primary' : ''}`}
            onClick={() => setSubTab(tab)}
          >
            {tab === 'products' ? 'Products & Packaging' : tab === 'categories' ? 'Categories' : tab === 'units' ? 'Units & Conversions' : 'Warehouses & Locations'}
          </button>
        ))}
      </div>

      {subTab === 'products' && (
        <GlassCard
          title="Product Catalog"
          subtitle="Unified batch-tracked & non-batch-tracked products (Group A + D11 + D21)"
          actions={
            <>
              <input
                className="glass-input"
                style={{ width: 220 }}
                placeholder="Search SKU or name..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
              {canWrite && (
                <>
                  {batchedProducts.length > 0 && (
                    <button type="button" className="glass-btn" onClick={() => setShowBatchModal(true)}>
                      + New Batch
                    </button>
                  )}
                  <button type="button" className="glass-btn" onClick={() => setShowPkgModal(true)}>+ Packaging (D11)</button>
                  <button type="button" className="glass-btn primary" onClick={() => setShowProdModal(true)}>+ New Product</button>
                </>
              )}
            </>
          }
        >
          <div className="glass-table-wrap">
            <table className="glass-table">
              <thead>
                <tr>
                  <th>SKU</th><th>Name</th><th>Category</th><th>Base Unit</th><th>Policy</th><th>Threshold</th><th>Status</th><th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filteredProducts.map((p) => {
                  const thumbUrl = resolveUploadPreviewUrl(p.image_url);
                  return (
                    <tr key={p.id}>
                      <td><code>{p.sku}</code></td>
                      <td>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                          {thumbUrl && (
                            <img
                              src={thumbUrl}
                              alt={p.name}
                              style={{ width: 28, height: 28, borderRadius: 6, objectFit: 'cover' }}
                            />
                          )}
                          <strong>{p.name}</strong>
                        </div>
                      </td>
                      <td>{catMap.get(p.category_id) || p.category_id}</td>
                      <td>{unitMap.get(p.base_unit_id) || p.base_unit_id}</td>
                      <td>
                        <StatusChip label={p.batch_tracking_enabled ? 'BATCHED' : 'NON-BATCH'} tone={p.batch_tracking_enabled ? 'info' : 'success'} />{' '}
                        {p.allow_fractional ? <StatusChip label={`DEC(${p.max_decimal_places})`} tone="warning" /> : null}
                      </td>
                      <td>{formatScaled(p.low_stock_threshold_scaled)}</td>
                      <td><StatusChip label={p.status} tone={p.status === 'ACTIVE' ? 'success' : 'danger'} /></td>
                      <td style={{ display: 'flex', gap: 6 }}>
                        {canWrite && (
                          <>
                            <button type="button" className="glass-btn" onClick={() => openEditProduct(p)}>
                              Edit
                            </button>
                            <button
                              type="button"
                              className="glass-btn"
                              onClick={() => (p.status === 'ACTIVE' ? setArchiveTarget(p) : void toggleArchiveProduct(p))}
                            >
                              {p.status === 'ACTIVE' ? 'Archive' : 'Restore'}
                            </button>
                          </>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <h3 style={{ marginTop: 20, marginBottom: 8, fontSize: '0.95rem' }}>Active Packaging Configurations (Group B)</h3>
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
            {packaging.filter((pk) => pk.is_active === 1).map((pk) => {
              const prod = products.find((p) => p.id === pk.product_id);
              return (
                <div key={pk.id} className="glass-card" style={{ padding: '10px 14px' }}>
                  <strong>{prod?.sku || pk.product_id}</strong>: 1 {unitMap.get(pk.packaging_unit_id)} = {pk.conversion_numerator}/{pk.conversion_denominator} base (v{pk.version})
                </div>
              );
            })}
          </div>
        </GlassCard>
      )}

      {subTab === 'categories' && (
        <GlassCard
          title="Categories"
          actions={canWrite ? <button type="button" className="glass-btn primary" onClick={() => setShowCatModal(true)}>+ New Category</button> : undefined}
        >
          <div className="glass-table-wrap">
            <table className="glass-table">
              <thead><tr><th>Name</th><th>Description</th><th>Status</th></tr></thead>
              <tbody>
                {categories.map((c) => (
                  <tr key={c.id}>
                    <td><strong>{c.name}</strong></td>
                    <td>{c.description}</td>
                    <td><StatusChip label={c.status} tone={c.status === 'ACTIVE' ? 'success' : 'warning'} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </GlassCard>
      )}

      {subTab === 'units' && (
        <div className="two-col">
          <GlassCard title="Global Units of Measure (D12)">
            <table className="glass-table">
              <thead><tr><th>Code</th><th>Name</th><th>Dimension</th></tr></thead>
              <tbody>
                {units.map((u) => (
                  <tr key={u.id}><td><code>{u.code}</code></td><td>{u.name}</td><td><StatusChip label={u.dimension} tone="info" /></td></tr>
                ))}
              </tbody>
            </table>
          </GlassCard>
          <GlassCard title="Exact Rational Unit Conversions (D13-D16)">
            <table className="glass-table">
              <thead><tr><th>From</th><th>To</th><th>Exact Ratio</th></tr></thead>
              <tbody>
                {conversions.map((c) => (
                  <tr key={c.id}>
                    <td>{unitMap.get(c.source_unit_id) || c.source_unit_id}</td>
                    <td>{unitMap.get(c.target_unit_id) || c.target_unit_id}</td>
                    <td><code>{c.ratio_numerator} / {c.ratio_denominator}</code></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </GlassCard>
        </div>
      )}

      {subTab === 'warehouses' && (
        <div className="two-col">
          <GlassCard
            title="Warehouses"
            actions={canWrite ? <button type="button" className="glass-btn primary" onClick={() => setShowWhModal(true)}>+ Warehouse</button> : undefined}
          >
            <table className="glass-table">
              <thead><tr><th>Code</th><th>Name</th><th>Address</th></tr></thead>
              <tbody>
                {warehouses.map((w) => (
                  <tr key={w.id}><td><code>{w.code}</code></td><td><strong>{w.name}</strong></td><td>{w.address}</td></tr>
                ))}
              </tbody>
            </table>
          </GlassCard>
          <GlassCard
            title="Storage Locations (GPS-Tagged)"
            actions={canWrite ? <button type="button" className="glass-btn primary" onClick={() => setShowLocModal(true)}>+ Location</button> : undefined}
          >
            <table className="glass-table">
              <thead><tr><th>Code</th><th>Name</th><th>Zone</th><th>GPS</th></tr></thead>
              <tbody>
                {locations.map((l) => (
                  <tr key={l.id}>
                    <td><code>{l.code}</code></td>
                    <td>{l.name}</td>
                    <td>{l.zone}</td>
                    <td>{l.latitude != null ? `${l.latitude.toFixed(4)}, ${l.longitude?.toFixed(4)}` : '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </GlassCard>
        </div>
      )}

      <GlassDialog open={showProdModal} title="Create Product" onClose={() => setShowProdModal(false)}>
        <form onSubmit={handleCreateProduct} style={{ display: 'grid', gap: 12 }}>
          <div className="form-grid">
            <label className="field-label">SKU<input className="glass-input" value={sku} onChange={(e) => setSku(e.target.value)} required /></label>
            <label className="field-label">Product Name<input className="glass-input" value={prodName} onChange={(e) => setProdName(e.target.value)} required /></label>
          </div>
          <div className="form-grid">
            <label className="field-label">
              Category
              <select className="glass-select" value={categoryId || categories[0]?.id || ''} onChange={(e) => setCategoryId(e.target.value)}>
                {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
              </select>
            </label>
            <label className="field-label">
              Base Unit (Non-Packaging)
              <select className="glass-select" value={baseUnitId} onChange={(e) => setBaseUnitId(e.target.value)}>
                {units.filter((u) => u.dimension !== 'PACKAGING').map((u) => <option key={u.id} value={u.id}>{u.code} — {u.name}</option>)}
              </select>
            </label>
          </div>
          <div className="form-grid">
            <label className="field-label">Barcode<input className="glass-input" value={barcode} onChange={(e) => setBarcode(e.target.value)} /></label>
            <label className="field-label">Low Stock Threshold<input type="number" step="0.000001" className="glass-input" value={threshold} onChange={(e) => setThreshold(e.target.value)} /></label>
          </div>
          <label style={{ display: 'flex', gap: 8, alignItems: 'center', fontSize: '0.88rem' }}>
            <input type="checkbox" checked={batchTracked} onChange={(e) => setBatchTracked(e.target.checked)} /> Enable Batch Tracking (Group A)
          </label>
          <label style={{ display: 'flex', gap: 8, alignItems: 'center', fontSize: '0.88rem' }}>
            <input type="checkbox" checked={allowFractional} onChange={(e) => setAllowFractional(e.target.checked)} /> Allow Fractional Quantities (D21)
          </label>
          {allowFractional && (
            <label className="field-label">
              Max Decimal Places (1–6)
              <select
                className="glass-select"
                value={maxDecimalPlaces}
                onChange={(e) => setMaxDecimalPlaces(Number(e.target.value))}
              >
                {[1, 2, 3, 4, 5, 6].map((d) => (
                  <option key={d} value={d}>{d} decimal place{d === 1 ? '' : 's'}</option>
                ))}
              </select>
            </label>
          )}
          <label className="field-label">
            Product Image (JPEG / PNG / WEBP)
            <input
              type="file"
              accept="image/jpeg,image/png,image/webp"
              className="glass-input"
              disabled={uploadingImage}
              onChange={(e) => void handleImageFileSelected(e.target.files?.[0], setCreateImageUrl)}
            />
          </label>
          {createImageUrl && (
            <span style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>Attached: {createImageUrl}</span>
          )}
          <button type="submit" className="glass-btn primary" disabled={uploadingImage}>
            {uploadingImage ? 'Uploading image…' : 'Create Product'}
          </button>
        </form>
      </GlassDialog>

      <GlassDialog
        open={editingProduct !== null}
        title={editingProduct ? `Edit Product — ${editingProduct.sku}` : 'Edit Product'}
        onClose={() => setEditingProduct(null)}
      >
        <form onSubmit={handleUpdateProduct} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Product Name
            <input className="glass-input" value={editName} onChange={(e) => setEditName(e.target.value)} required />
          </label>
          <label className="field-label">
            Category
            <select className="glass-select" value={editCategoryId} onChange={(e) => setEditCategoryId(e.target.value)}>
              {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
            </select>
          </label>
          <div className="form-grid">
            <label className="field-label">
              Barcode
              <input className="glass-input" value={editBarcode} onChange={(e) => setEditBarcode(e.target.value)} />
            </label>
            <label className="field-label">
              Low Stock Threshold
              <input type="number" step="0.000001" className="glass-input" value={editThreshold} onChange={(e) => setEditThreshold(e.target.value)} />
            </label>
          </div>
          <label style={{ display: 'flex', gap: 8, alignItems: 'center', fontSize: '0.88rem' }}>
            <input
              type="checkbox"
              checked={editAllowFractional}
              onChange={(e) => setEditAllowFractional(e.target.checked)}
            /> Allow Fractional Quantities (D21)
          </label>
          {editAllowFractional && (
            <label className="field-label">
              Max Decimal Places (1–6)
              <select
                className="glass-select"
                value={editMaxDecimals}
                onChange={(e) => setEditMaxDecimals(Number(e.target.value))}
              >
                {[1, 2, 3, 4, 5, 6].map((d) => (
                  <option key={d} value={d}>{d} decimal place{d === 1 ? '' : 's'}</option>
                ))}
              </select>
            </label>
          )}
          <label className="field-label">
            Replace Product Image (JPEG / PNG / WEBP)
            <input
              type="file"
              accept="image/jpeg,image/png,image/webp"
              className="glass-input"
              disabled={uploadingImage}
              onChange={(e) => void handleImageFileSelected(e.target.files?.[0], setEditImageUrl)}
            />
          </label>
          {editImageUrl && (
            <span style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>Image: {editImageUrl}</span>
          )}
          <button type="submit" className="glass-btn primary" disabled={uploadingImage}>
            Save Changes
          </button>
        </form>
      </GlassDialog>

      <GlassDialog open={showBatchModal} title="Create Physical Batch (D05)" onClose={() => setShowBatchModal(false)}>
        <form onSubmit={handleCreateBatch} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Batch-Tracked Product
            <select
              className="glass-select"
              value={batchProdId || batchedProducts[0]?.id || ''}
              onChange={(e) => setBatchProdId(e.target.value)}
            >
              {batchedProducts.map((p) => (
                <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>
              ))}
            </select>
          </label>
          <label className="field-label">
            Batch / Lot Number
            <input
              className="glass-input"
              placeholder="e.g. LOT-2026-099"
              value={batchNumber}
              onChange={(e) => setBatchNumber(e.target.value)}
              required
            />
          </label>
          <div className="form-grid">
            <label className="field-label">
              Manufactured Date (Optional)
              <input type="date" className="glass-input" value={batchMfgDate} onChange={(e) => setBatchMfgDate(e.target.value)} />
            </label>
            <label className="field-label">
              Expiry Date (Optional)
              <input type="date" className="glass-input" value={batchExpiryDate} onChange={(e) => setBatchExpiryDate(e.target.value)} />
            </label>
          </div>
          <button type="submit" className="glass-btn primary">Create Batch</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showCatModal} title="Create Category" onClose={() => setShowCatModal(false)}>
        <form onSubmit={handleCreateCategory} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">Name<input className="glass-input" value={catName} onChange={(e) => setCatName(e.target.value)} required /></label>
          <label className="field-label">Description<input className="glass-input" value={catDesc} onChange={(e) => setCatDesc(e.target.value)} /></label>
          <button type="submit" className="glass-btn primary">Save Category</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showWhModal} title="Create Warehouse" onClose={() => setShowWhModal(false)}>
        <form onSubmit={handleCreateWarehouse} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">Code<input className="glass-input" value={whCode} onChange={(e) => setWhCode(e.target.value)} required /></label>
          <label className="field-label">Name<input className="glass-input" value={whName} onChange={(e) => setWhName(e.target.value)} required /></label>
          <label className="field-label">Address<input className="glass-input" value={whAddr} onChange={(e) => setWhAddr(e.target.value)} /></label>
          <button type="submit" className="glass-btn primary">Save Warehouse</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showLocModal} title="Create Storage Location" onClose={() => setShowLocModal(false)}>
        <form onSubmit={handleCreateLocation} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Warehouse
            <select className="glass-select" value={locWhId || warehouses[0]?.id || ''} onChange={(e) => setLocWhId(e.target.value)}>
              {warehouses.map((w) => <option key={w.id} value={w.id}>{w.code} — {w.name}</option>)}
            </select>
          </label>
          <label className="field-label">Code<input className="glass-input" value={locCode} onChange={(e) => setLocCode(e.target.value)} required /></label>
          <label className="field-label">Name<input className="glass-input" value={locName} onChange={(e) => setLocName(e.target.value)} required /></label>
          <div className="form-grid">
            <label className="field-label">Latitude<input className="glass-input" value={locLat} onChange={(e) => setLocLat(e.target.value)} placeholder="30.2672" /></label>
            <label className="field-label">Longitude<input className="glass-input" value={locLng} onChange={(e) => setLocLng(e.target.value)} placeholder="-97.7431" /></label>
          </div>
          <button type="submit" className="glass-btn primary">Save Location</button>
        </form>
      </GlassDialog>

      <GlassDialog open={showPkgModal} title="Versioned Packaging Configuration (D11)" onClose={() => setShowPkgModal(false)}>
        <form onSubmit={handleCreatePackaging} style={{ display: 'grid', gap: 12 }}>
          <label className="field-label">
            Product
            <select className="glass-select" value={pkgProdId || products[0]?.id || ''} onChange={(e) => setPkgProdId(e.target.value)}>
              {products.map((p) => <option key={p.id} value={p.id}>{p.sku} — {p.name}</option>)}
            </select>
          </label>
          <label className="field-label">
            Packaging Unit
            <select className="glass-select" value={pkgUnitId} onChange={(e) => setPkgUnitId(e.target.value)}>
              {units.filter((u) => u.dimension === 'PACKAGING').map((u) => <option key={u.id} value={u.id}>{u.code} — {u.name}</option>)}
            </select>
          </label>
          <label className="field-label">Base Units per Package<input type="number" min="1" className="glass-input" value={pkgNum} onChange={(e) => setPkgNum(e.target.value)} required /></label>
          <button type="submit" className="glass-btn primary">Save New Version</button>
        </form>
      </GlassDialog>

      <GlassConfirmModal
        open={archiveTarget !== null}
        title="Archive Product?"
        message={archiveTarget ? `Archive ${archiveTarget.sku} (${archiveTarget.name})? Archived products cannot receive new stock movements.` : ''}
        confirmLabel="Archive Product"
        isDestructive
        onCancel={() => setArchiveTarget(null)}
        onConfirm={() => {
          if (archiveTarget) void toggleArchiveProduct(archiveTarget);
        }}
      />
    </div>
  );
}
