import { useEffect, useState } from "react";
import axios from "axios";
import * as XLSX from "xlsx";
import Title from "../../extra/Title";
import Button from "../../extra/Button";
import { setToast } from "../../../util/toast";
import { IconPlus, IconFileSpreadsheet, IconBan, IconTicket } from "@tabler/icons-react";

const date = (v) => (v ? new Date(v).toLocaleString("en-IN") : "—");

const styles = {
  panel: {
    border: "1px solid var(--new-border-color)",
    borderRadius: "var(--radius-sm)",
    background: "#fff",
  },
  th: {
    fontSize: 11,
    fontWeight: 600,
    textTransform: "uppercase",
    letterSpacing: "0.04em",
    color: "#64748b",
    whiteSpace: "nowrap",
    borderBottom: "1px solid var(--new-border-color)",
    background: "#f8fafc",
  },
  td: { fontSize: 13, color: "#0f172a", whiteSpace: "nowrap", verticalAlign: "middle" },
};

function StatusBadge({ status }) {
  const map = {
    ACTIVE: { bg: "#ecfdf5", border: "#a7f3d0", color: "#047857" },
    REDEEMED: { bg: "#eff6ff", border: "#bfdbfe", color: "#1d4ed8" },
    DISABLED: { bg: "#f8fafc", border: "#e2e8f0", color: "#64748b" },
  };
  const c = map[status] || map.DISABLED;
  return (
    <span
      style={{
        fontSize: 11,
        fontWeight: 600,
        padding: "2px 8px",
        borderRadius: "var(--radius-sm)",
        border: `1px solid ${c.border}`,
        background: c.bg,
        color: c.color,
      }}
    >
      {status}
    </span>
  );
}

export default function RedeemCodeManagement() {
  const [batches, setBatches] = useState([]);
  const [loadingBatches, setLoadingBatches] = useState(false);

  const [selectedBatch, setSelectedBatch] = useState(null);
  const [codes, setCodes] = useState([]);
  const [loadingCodes, setLoadingCodes] = useState(false);

  const [openModal, setOpenModal] = useState(false);
  const [form, setForm] = useState({ amountCoins: "", quantity: "", label: "" });
  const [generating, setGenerating] = useState(false);

  const fetchBatches = () => {
    setLoadingBatches(true);
    axios
      .get("admin/redeemCode/batches")
      .then((res) => {
        setLoadingBatches(false);
        if (res.data.status) setBatches(res.data.batches || []);
        else setToast("error", res.data.message);
      })
      .catch((err) => {
        setLoadingBatches(false);
        setToast("error", err.response?.data?.message || err.message);
      });
  };

  useEffect(() => {
    fetchBatches();
  }, []);

  const fetchCodes = (batch) => {
    setSelectedBatch(batch);
    setLoadingCodes(true);
    axios
      .get("admin/redeemCode/codes", { params: { batchId: batch._id || batch.id } })
      .then((res) => {
        setLoadingCodes(false);
        if (res.data.status) setCodes(res.data.codes || []);
        else setToast("error", res.data.message);
      })
      .catch((err) => {
        setLoadingCodes(false);
        setToast("error", err.response?.data?.message || err.message);
      });
  };

  const setField = (key) => (e) => setForm((f) => ({ ...f, [key]: e.target.value }));

  const handleGenerate = (e) => {
    e.preventDefault();
    const amountCoins = Number(form.amountCoins);
    const quantity = Number(form.quantity);
    if (!Number.isInteger(amountCoins) || amountCoins <= 0) {
      setToast("warning", "Enter a whole number of coins (greater than 0) for each code.");
      return;
    }
    if (!Number.isInteger(quantity) || quantity <= 0) {
      setToast("warning", "Enter how many codes to generate (a whole number greater than 0).");
      return;
    }
    setGenerating(true);
    axios
      .post("admin/redeemCode/generate", { amountCoins, quantity, label: form.label })
      .then((res) => {
        setGenerating(false);
        if (res.data.status) {
          setToast("success", res.data.message);
          setOpenModal(false);
          setForm({ amountCoins: "", quantity: "", label: "" });
          fetchBatches();
          // Jump straight to the new batch's codes so they can be exported right away.
          setSelectedBatch(res.data.batch);
          setCodes(res.data.codes || []);
        } else {
          setToast("error", res.data.message);
        }
      })
      .catch((err) => {
        setGenerating(false);
        setToast("error", err.response?.data?.message || err.message);
      });
  };

  const handleDisable = (code) => {
    if (!window.confirm(`Disable code ${code.displayCode || code.code}? It will no longer be redeemable.`)) return;
    axios
      .post("admin/redeemCode/disable", { code: code.code })
      .then((res) => {
        if (res.data.status) {
          setToast("success", res.data.message);
          setCodes((prev) => prev.map((c) => (c.code === code.code ? { ...c, status: "DISABLED" } : c)));
        } else {
          setToast("error", res.data.message);
        }
      })
      .catch((err) => setToast("error", err.response?.data?.message || err.message));
  };

  const exportToExcel = () => {
    if (!codes.length) return;
    const rows = codes.map((c, i) => ({
      "No.": i + 1,
      "Redeem Code": c.displayCode || c.code,
      "Amount (Coins)": c.amountCoins,
      Status: c.status,
      "Redeemed By": c.redeemedByUserName || "",
      "Redeemed At": c.redeemedAt ? new Date(c.redeemedAt).toLocaleString("en-IN") : "",
      "Created At": c.createdAt ? new Date(c.createdAt).toLocaleString("en-IN") : "",
    }));
    const sheet = XLSX.utils.json_to_sheet(rows);
    sheet["!cols"] = [{ wch: 6 }, { wch: 22 }, { wch: 14 }, { wch: 12 }, { wch: 24 }, { wch: 22 }, { wch: 22 }];
    const workbook = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(workbook, sheet, "Redeem Codes");
    const labelSlug = (selectedBatch?.label || selectedBatch?._id || "batch").toString().trim().replace(/[^a-z0-9]+/gi, "-").slice(0, 40);
    XLSX.writeFile(workbook, `redeem-codes-${labelSlug}-${new Date().toISOString().slice(0, 10)}.xlsx`);
  };

  return (
    <div className="mainPage p-4">
      <div className="d-flex justify-content-between align-items-center mb-3">
        <Title name="Redeem Codes (Gift Cards)" />
        <Button btnIcon={<IconPlus size={18} />} btnName="Generate Codes" onClick={() => setOpenModal(true)} />
      </div>

      <div style={styles.panel} className="mb-4">
        <div className="d-flex justify-content-between align-items-center px-3 py-2" style={{ borderBottom: "1px solid var(--new-border-color)" }}>
          <span style={{ fontSize: 14, fontWeight: 600, color: "#0f172a" }}>
            Batches <span className="text-muted fw-normal">({batches.length})</span>
          </span>
        </div>
        <div className="table-responsive">
          <table className="table table-hover mb-0">
            <thead>
              <tr>
                {["Label", "Amount / code", "Codes", "Redeemed", "Disabled", "Created by", "Created at", ""].map((h) => (
                  <th key={h} style={styles.th}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loadingBatches ? (
                <tr><td colSpan={8} className="text-center text-muted py-4" style={{ fontSize: 13 }}>Loading…</td></tr>
              ) : batches.length === 0 ? (
                <tr><td colSpan={8} className="text-center text-muted py-4" style={{ fontSize: 13 }}>No redeem codes generated yet.</td></tr>
              ) : (
                batches.map((b) => {
                  const id = b._id || b.id;
                  const active = (selectedBatch?._id || selectedBatch?.id) === id;
                  return (
                    <tr key={id} style={active ? { background: "#f8fafc" } : undefined}>
                      <td style={styles.td}>{b.label || <span className="text-muted">—</span>}</td>
                      <td style={styles.td}>{b.amountCoins} coins</td>
                      <td style={styles.td}>{b.totalCount}{b.requestedQuantity && b.requestedQuantity !== b.totalCount ? ` / ${b.requestedQuantity} requested` : ""}</td>
                      <td style={styles.td}>{b.redeemedCount || 0}</td>
                      <td style={styles.td}>{b.disabledCount || 0}</td>
                      <td style={styles.td}>{b.createdByName || "—"}</td>
                      <td style={styles.td}>{date(b.createdAt)}</td>
                      <td style={styles.td}>
                        <button className="btn btn-sm btn-light border" style={{ borderRadius: "var(--radius-sm)" }} onClick={() => fetchCodes(b)}>
                          View codes
                        </button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {selectedBatch && (
        <div style={styles.panel}>
          <div className="d-flex justify-content-between align-items-center px-3 py-2" style={{ borderBottom: "1px solid var(--new-border-color)" }}>
            <span style={{ fontSize: 14, fontWeight: 600, color: "#0f172a" }}>
              <IconTicket size={16} className="me-1" style={{ verticalAlign: "-3px" }} />
              Codes — {selectedBatch.label || (selectedBatch._id || selectedBatch.id)}{" "}
              <span className="text-muted fw-normal">({codes.length})</span>
            </span>
            <button className="btn btn-sm text-white" style={{ background: "var(--new-color)", borderRadius: "var(--radius-sm)" }} onClick={exportToExcel} disabled={!codes.length}>
              <IconFileSpreadsheet size={16} className="me-1" style={{ verticalAlign: "-3px" }} />
              Export to Excel
            </button>
          </div>
          <div className="table-responsive" style={{ maxHeight: 480, overflowY: "auto" }}>
            <table className="table table-hover mb-0">
              <thead>
                <tr>
                  {["#", "Redeem Code", "Amount", "Status", "Redeemed by", "Redeemed at", ""].map((h) => (
                    <th key={h} style={styles.th}>{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {loadingCodes ? (
                  <tr><td colSpan={7} className="text-center text-muted py-4" style={{ fontSize: 13 }}>Loading…</td></tr>
                ) : codes.length === 0 ? (
                  <tr><td colSpan={7} className="text-center text-muted py-4" style={{ fontSize: 13 }}>No codes in this batch.</td></tr>
                ) : (
                  codes.map((c, idx) => (
                    <tr key={c.code}>
                      <td style={styles.td}>{idx + 1}</td>
                      <td style={styles.td}><code>{c.displayCode || c.code}</code></td>
                      <td style={styles.td}>{c.amountCoins} coins</td>
                      <td style={styles.td}><StatusBadge status={c.status} /></td>
                      <td style={styles.td}>{c.redeemedByUserName || "—"}</td>
                      <td style={styles.td}>{c.redeemedAt ? date(c.redeemedAt) : "—"}</td>
                      <td style={styles.td}>
                        {c.status === "ACTIVE" && (
                          <button className="btn btn-sm btn-light border text-danger" style={{ borderRadius: "var(--radius-sm)" }} onClick={() => handleDisable(c)} title="Disable this code">
                            <IconBan size={14} />
                          </button>
                        )}
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {openModal && (
        <div className="modal show d-block" style={{ backgroundColor: "rgba(0,0,0,0.5)" }}>
          <div className="modal-dialog modal-dialog-centered">
            <div className="modal-content">
              <form onSubmit={handleGenerate}>
                <div className="modal-header">
                  <h5 className="modal-title">Generate Redeem Codes</h5>
                  <button type="button" className="btn-close" onClick={() => setOpenModal(false)}></button>
                </div>
                <div className="modal-body">
                  <div className="mb-3">
                    <label className="form-label">Coins per code</label>
                    <input
                      type="number"
                      min="1"
                      step="1"
                      className="form-control"
                      placeholder="e.g. 500"
                      value={form.amountCoins}
                      onChange={setField("amountCoins")}
                      required
                    />
                  </div>
                  <div className="mb-3">
                    <label className="form-label">How many codes</label>
                    <input
                      type="number"
                      min="1"
                      max="500"
                      step="1"
                      className="form-control"
                      placeholder="e.g. 100"
                      value={form.quantity}
                      onChange={setField("quantity")}
                      required
                    />
                    <div className="form-text">Up to 500 codes per batch. Run it again for more.</div>
                  </div>
                  <div className="mb-1">
                    <label className="form-label">Label (optional)</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="e.g. Diwali 2026 gift cards"
                      value={form.label}
                      onChange={setField("label")}
                      maxLength={120}
                    />
                  </div>
                </div>
                <div className="modal-footer">
                  <button type="button" className="btn btn-secondary" onClick={() => setOpenModal(false)}>Cancel</button>
                  <button type="submit" className="btn text-white" style={{ background: "var(--new-color)" }} disabled={generating}>
                    {generating ? "Generating…" : "Generate"}
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
