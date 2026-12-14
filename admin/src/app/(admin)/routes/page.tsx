"use client";

import { useMemo, useState } from "react";
import toast from "react-hot-toast";
import {
  RouteModal,
  VehicleModal,
} from "@/components/masters/RouteMasterModals";
import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { ConfirmDialog } from "@/components/ui/ConfirmDialog";
import { DataTable, type DataColumn } from "@/components/ui/DataTable";
import { Input } from "@/components/ui/FormField";
import { useApi } from "@/hooks/useApi";
import { ApiError, handleApiError } from "@/lib/api";
import { formatTime } from "@/lib/format";
import { citiesApi, routesApi, techniciansApi, vehiclesApi } from "@/lib/services";
import type { Route, Vehicle } from "@/types/api";

type Editing =
  | { kind: "route"; item: Route | null }
  | { kind: "vehicle"; item: Vehicle | null }
  | null;

type Deleting =
  | { kind: "route"; item: Route }
  | { kind: "vehicle"; item: Vehicle }
  | null;

export default function RoutesPage() {
  const routes = useApi(() => routesApi.list(), []);
  const vehicles = useApi(() => vehiclesApi.list(), []);
  const techs = useApi(() => techniciansApi.list(), []);
  const cities = useApi(() => citiesApi.list(), []);
  const [editing, setEditing] = useState<Editing>(null);
  const [deleting, setDeleting] = useState<Deleting>(null);
  const [routeQ, setRouteQ] = useState("");
  const [vehicleQ, setVehicleQ] = useState("");

  const routeRows = useMemo(() => {
    const s = routeQ.trim().toLowerCase();
    if (!s) return routes.data;
    return (routes.data ?? []).filter((r) =>
      [r.name, r.vehicleName, r.vehiclePlate, r.areaDescription, r.city, ...r.technicians.map((t) => t.name)].some((v) =>
        (v ?? "").toLowerCase().includes(s),
      ),
    );
  }, [routes.data, routeQ]);

  const vehicleRows = useMemo(() => {
    const s = vehicleQ.trim().toLowerCase();
    if (!s) return vehicles.data;
    return (vehicles.data ?? []).filter((v) =>
      [v.name, v.plate, v.capacity].some((x) => (x ?? "").toLowerCase().includes(s)),
    );
  }, [vehicles.data, vehicleQ]);

  const routeCols = useMemo<DataColumn<Route>[]>(
    () => [
      {
        id: "name",
        header: "Route",
        cell: ({ row }) => <b>{row.original.name}</b>,
      },
      {
        id: "vehicle",
        header: "Vehicle",
        cell: ({ row }) =>
          row.original.vehicleName ? (
            <>
              {row.original.vehicleName} <span className="text-xs text-muted">{row.original.vehiclePlate}</span>
            </>
          ) : (
            "—"
          ),
      },
      {
        id: "techs",
        header: "Resources",
        cell: ({ row }) =>
          row.original.technicians.length
            ? row.original.technicians.map((t) => (
                <span key={t.id} className="pill">
                  {t.name}
                </span>
              ))
            : "—",
      },
      {
        id: "area",
        header: "Service area",
        cell: ({ row }) => (
          <>
            {row.original.areaDescription || "—"}
            {row.original.city && <div className="text-xs text-muted">{row.original.city}</div>}
          </>
        ),
      },
      { id: "start", header: "Start", cell: ({ row }) => formatTime(row.original.startTime) },
      {
        id: "actions",
        header: "Actions",
        meta: { className: "text-right whitespace-nowrap" },
        cell: ({ row }) => (
          <div className="inline-flex gap-1">
            <Button variant="secondary" size="sm" onClick={() => setEditing({ kind: "route", item: row.original })}>
              Edit
            </Button>
            <Button variant="danger" size="sm" onClick={() => setDeleting({ kind: "route", item: row.original })}>
              Delete
            </Button>
          </div>
        ),
      },
    ],
    [],
  );

  const vehicleCols = useMemo<DataColumn<Vehicle>[]>(
    () => [
      {
        id: "name",
        header: "Vehicle",
        cell: ({ row }) => (
          <>
            <b>{row.original.name}</b> <span className="text-xs text-muted">{row.original.capacity}</span>
          </>
        ),
      },
      { id: "plate", header: "Plate", cell: ({ row }) => row.original.plate },
      {
        id: "actions",
        header: "Actions",
        meta: { className: "text-right whitespace-nowrap" },
        cell: ({ row }) => (
          <div className="inline-flex gap-1">
            <Button variant="secondary" size="sm" onClick={() => setEditing({ kind: "vehicle", item: row.original })}>
              Edit
            </Button>
            <Button variant="danger" size="sm" onClick={() => setDeleting({ kind: "vehicle", item: row.original })}>
              Del
            </Button>
          </div>
        ),
      },
    ],
    [],
  );

  const reloadAll = () => {
    routes.reload({ silent: true });
    vehicles.reload({ silent: true });
    techs.reload({ silent: true });
  };

  const confirmDelete = async () => {
    if (!deleting) return;
    try {
      if (deleting.kind === "route") await routesApi.remove(deleting.item.id);
      if (deleting.kind === "vehicle") await vehiclesApi.remove(deleting.item.id);
      toast.success(`${deleting.item.name} deleted`);
      setDeleting(null);
      reloadAll();
    } catch (err) {
      if (err instanceof ApiError && err.status === 409) {
        setDeleting(null);
        toast.error(err.message || "This route still has open appointments — reassign them first.");
      } else {
        handleApiError(err);
      }
    }
  };

  return (
    <>
      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <Card
          title="🚚 Routes"
          actions={<Button onClick={() => setEditing({ kind: "route", item: null })}>＋ New Route</Button>}
        >
          <div className="mb-3">
            <Input
              className="w-full max-w-[260px]"
              placeholder="Search routes…"
              value={routeQ}
              onChange={(e) => setRouteQ(e.target.value)}
            />
          </div>
          <DataTable
            columns={routeCols}
            data={routeRows}
            loading={routes.loading}
            error={routes.error}
            onRetry={() => routes.reload()}
            emptyText={routeQ.trim() ? "No routes match your search." : "No routes yet."}
          />
        </Card>

        <Card
          title="🚐 Vehicles"
          actions={
            <Button onClick={() => setEditing({ kind: "vehicle", item: null })}>＋ Add Vehicle</Button>
          }
        >
          <div className="mb-3">
            <Input
              className="w-full max-w-[260px]"
              placeholder="Search vehicles…"
              value={vehicleQ}
              onChange={(e) => setVehicleQ(e.target.value)}
            />
          </div>
          <DataTable
            columns={vehicleCols}
            data={vehicleRows}
            loading={vehicles.loading}
            error={vehicles.error}
            onRetry={() => vehicles.reload()}
            emptyText={vehicleQ.trim() ? "No vehicles match your search." : "No vehicles yet."}
          />
        </Card>
      </div>
      {editing?.kind === "route" && (
        <RouteModal
          route={editing.item}
          vehicles={vehicles.data ?? []}
          technicians={techs.data ?? []}
          cities={cities.data ?? []}
          onCitiesChanged={() => cities.reload({ silent: true })}
          onClose={() => setEditing(null)}
          onSaved={reloadAll}
        />
      )}
      {editing?.kind === "vehicle" && (
        <VehicleModal vehicle={editing.item} onClose={() => setEditing(null)} onSaved={reloadAll} />
      )}

      <ConfirmDialog
        open={!!deleting}
        title={
          deleting?.kind === "route" ? "Delete route" : "Delete vehicle"
        }
        message={
          deleting && (
            <>
              <p>
                Delete <b>{deleting.item.name}</b>?
              </p>
              {deleting.kind === "route" && (
                <p className="mt-2 text-xs text-danger">
                  Routes with open appointments can&apos;t be deleted — reassign them first.
                </p>
              )}
            </>
          )
        }
        onClose={() => setDeleting(null)}
        onConfirm={confirmDelete}
      />
    </>
  );
}
