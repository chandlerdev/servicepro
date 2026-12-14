"use client";

import { useMemo, useState } from "react";
import toast from "react-hot-toast";
import { TechnicianModal } from "@/components/masters/RouteMasterModals";
import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { ConfirmDialog } from "@/components/ui/ConfirmDialog";
import { DataTable, type DataColumn } from "@/components/ui/DataTable";
import { Input } from "@/components/ui/FormField";
import { Badge } from "@/components/ui/StatusBadge";
import { useApi } from "@/hooks/useApi";
import { handleApiError } from "@/lib/api";
import { techniciansApi } from "@/lib/services";
import type { Technician } from "@/types/api";

/** Admin → Resources / Technicians. */
export default function TechniciansPage() {
  const techs = useApi(() => techniciansApi.list(), []);
  const [editing, setEditing] = useState<Technician | "new" | null>(null);
  const [deleting, setDeleting] = useState<Technician | null>(null);
  const [q, setQ] = useState("");

  const rows = useMemo(() => {
    const s = q.trim().toLowerCase();
    if (!s) return techs.data;
    return (techs.data ?? []).filter((t) =>
      [t.name, t.email, t.phone, t.skills].some((v) => (v ?? "").toLowerCase().includes(s)),
    );
  }, [techs.data, q]);

  const cols = useMemo<DataColumn<Technician>[]>(
    () => [
      {
        id: "name",
        header: "Name",
        cell: ({ row }) => (
          <>
            <b>{row.original.name}</b>
            <div className="text-xs text-muted">{row.original.email}</div>
          </>
        ),
      },
      { id: "phone", header: "Phone", cell: ({ row }) => <span className="whitespace-nowrap">{row.original.phone}</span> },
      { id: "skills", header: "Skills", cell: ({ row }) => row.original.skills },
      {
        id: "app",
        header: "App login",
        cell: ({ row }) =>
          row.original.hasLogin ? (
            <Badge tone="green">✓ Enabled</Badge>
          ) : (
            <Badge tone="grey" title="Edit the resource and set a password">
              None — set a password
            </Badge>
          ),
      },
      {
        id: "actions",
        header: "Actions",
        meta: { className: "text-right whitespace-nowrap" },
        cell: ({ row }) => (
          <div className="inline-flex gap-1">
            <Button variant="secondary" size="sm" onClick={() => setEditing(row.original)}>
              Edit
            </Button>
            <Button variant="danger" size="sm" onClick={() => setDeleting(row.original)}>
              Del
            </Button>
          </div>
        ),
      },
    ],
    [],
  );

  const confirmDelete = async () => {
    if (!deleting) return;
    try {
      await techniciansApi.remove(deleting.id);
      toast.success(`${deleting.name} deleted`);
      setDeleting(null);
      techs.reload({ silent: true });
    } catch (err) {
      handleApiError(err);
    }
  };

  return (
    <>
      <Card
        title={
          <>
            👷 Resources / Technicians{" "}
            {techs.data && <span className="text-xs font-normal text-muted">{techs.data.length} total</span>}
          </>
        }
        actions={<Button onClick={() => setEditing("new")}>＋ Add</Button>}
      >
        <div className="mb-3 flex flex-wrap gap-2">
          <Input
            className="w-[260px]"
            placeholder="Search name, email, phone, skills…"
            value={q}
            onChange={(e) => setQ(e.target.value)}
          />
        </div>
        <DataTable
          columns={cols}
          data={rows}
          loading={techs.loading}
          error={techs.error}
          onRetry={() => techs.reload()}
          emptyText={q.trim() ? "No resources match your search." : "No technicians yet."}
        />
      </Card>

      {editing && (
        <TechnicianModal
          technician={editing === "new" ? null : editing}
          onClose={() => setEditing(null)}
          onSaved={() => techs.reload({ silent: true })}
        />
      )}

      <ConfirmDialog
        open={!!deleting}
        title="Delete resource"
        message={
          deleting && (
            <>
              <p>
                Delete <b>{deleting.name}</b>?
              </p>
              <p className="mt-2 text-xs text-muted">They will be removed from any routes they are assigned to.</p>
            </>
          )
        }
        onClose={() => setDeleting(null)}
        onConfirm={confirmDelete}
      />
    </>
  );
}
