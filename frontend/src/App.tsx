import { useState } from 'react'
import heroImg from './assets/hero.png'
import reactLogo from './assets/react.svg'
import viteLogo from './assets/vite.svg'
import './App.css'

type ParkingLot = {
  lot_id: number;
  lot_name: string;
  address: string;
  lot_type: string;
  hourly_rate: number;
};

type ParkingSpace = {
  lot_id: number;
  space_number: string;
  level_number: number;
  space_type: string;
  status: string;
  is_covered: number;
};

type ParkingSession = {
  session_id: number;
  vehicle_id: number;
  lot_id: number;
  space_number: string;
  entry_time: string;
  exit_time: string | null;
  status: string;
  total_fee: number | null;
};

function App() {
  const [lots, setLots] = useState<ParkingLot[]>([]);
  const [spaces, setSpaces] = useState<ParkingSpace[]>([]);
  const [sessions, setSessions] = useState<ParkingSession[]>([]);
  const [view, setView] = useState<
  "lots" | "spaces" | "sessions" | "queries" | null
>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [selectedLot, setSelectedLot] = useState("all");
  const [selectedStatus, setSelectedStatus] = useState("all");
  const [sessionSearch, setSessionSearch] = useState("");
  const [spaceSearch, setSpaceSearch] = useState("");
  const [showAddLot, setShowAddLot] = useState(false);
  const [editingLotId, setEditingLotId] = useState<number | null>(null);
  const [queryLoading, setQueryLoading] = useState(false);
  const [queryError, setQueryError] = useState("");
  const [queryResults, setQueryResults] = useState<
    Record<string, unknown>[]
  >([]);

  const [queryColumns, setQueryColumns] = useState<string[]>([]);
  const [selectedQuery, setSelectedQuery] = useState("1");


  const [newLot, setNewLot] = useState({
    lot_name: "",
    address: "",
    lot_type: "SURFACE",
    hourly_rate: ""
  });
  
  const [editLot, setEditLot] = useState({
    lot_name: "",
    address: "",
    lot_type: "SURFACE",
    hourly_rate: ""
  });


  
  async function executeQuery() {
    setView("queries");
    setQueryLoading(true);
    setQueryError("");
    setQueryResults([]);
    setQueryColumns([]);

    try {
      const response = await fetch(
        `http://127.0.0.1:8000/api/queries/advanced/${selectedQuery}`
      );

      if (!response.ok) {
        throw new Error("Failed to execute query");
      }

      const data = await response.json();

      setQueryColumns(data.columns);
      setQueryResults(data.rows);
    } catch (error) {
      console.error("Query error:", error);
      setQueryError("Could not execute the selected query.");
    } finally {
      setQueryLoading(false);
    }
  }
    
  async function fetchData(
    selectedView: "lots" | "spaces" | "sessions"
  ) {
    setView(selectedView);
    setLoading(true);
    setError("");

    try {
      const response = await fetch(
        `http://127.0.0.1:8000/api/${selectedView}`
      );

      if (!response.ok) {
        throw new Error("Failed to fetch data");
      }

      const data = await response.json();

      if (selectedView === "lots") {
        setLots(data);
      } else if (selectedView === "spaces") {
        setSpaces(data);
      } else {
        setSessions(data);
      }
    } catch {
      setError("Could not retrieve data from FastAPI.");
    } finally {
      setLoading(false);
    }
  } 

  return (
    <div>
      <h1>Smart Parking & Traffic Management</h1>

      <button onClick={() => fetchData("lots")}>
        View Parking Lots
      </button>

      <button onClick={() => fetchData("sessions")}>
        View Parking Sessions
      </button>

      <button onClick={() => fetchData("spaces")}>
        View Parking Spaces
      </button>

      <button
        type="button"
        onClick={() => {
          setView("queries");
          setError("");
        }}
      >
        Database Queries
      </button>
      
    {view === "spaces" && (
      <div className="filter-container">
        <label htmlFor="lot-filter">Filter by Parking Lot:</label>
        <select
          id="lot-filter"
          value={selectedLot}
          onChange={(e) => setSelectedLot(e.target.value)}
        >
          <option value="all">All Parking Lots</option>
          <option value="1">Uptown Waterloo Public Garage</option>
          <option value="2">King & Princess Surface Lot</option>
          <option value="3">Kitchener City Hall Garage</option>
          <option value="4">University Ave Street Parking</option>
          <option value="5">Waterloo Park West Lot</option>
        </select>
        <input
          type="text"
          placeholder="Search parking spaces..."
          value={spaceSearch}
          onChange={(e) => setSpaceSearch(e.target.value)}
        />
      </div>
    )}

    
    {view === "sessions" && (
      <div className="filter-container">
        <label htmlFor="status-filter">
          Filter by Session Status:
        </label>

        <select
          id="status-filter"
          value={selectedStatus}
          onChange={(e) => setSelectedStatus(e.target.value)}
        >
          <option value="all">All Sessions</option>
          <option value="ACTIVE">Active</option>
          <option value="COMPLETED">Completed</option>
        </select>
        <input
          type="text"
          placeholder="Search sessions..."
          value={sessionSearch}
          onChange={(e) => setSessionSearch(e.target.value)}
        />
      </div>
    )}

      {loading && <p>Loading...</p>}
      {error && <p>{error}</p>}

      {view === "lots" && !loading && !error && (
        <div className="add-lot-container">
          <button onClick={() => setShowAddLot(!showAddLot)}>
            {showAddLot ? "Cancel" : "+ Add Parking Lot"}
          </button>

          {showAddLot && (
            <form
              onSubmit={async (e) => {
                e.preventDefault();

                try {
                  const response = await fetch(
                    "http://127.0.0.1:8000/api/lots",
                    {
                      method: "POST",
                      headers: {
                        "Content-Type": "application/json"
                      },
                      body: JSON.stringify({
                        ...newLot,
                        hourly_rate: Number(newLot.hourly_rate)
                      })
                    }
                  );

                  if (!response.ok) {
                    throw new Error("Failed to create parking lot");
                  }

                  alert("Parking lot created successfully!");

                  setNewLot({
                    lot_name: "",
                    address: "",
                    lot_type: "SURFACE",
                    hourly_rate: ""
                  });

                  setShowAddLot(false);
                  await fetchData("lots");
                } catch {
                  alert("Error creating parking lot");
                }
              }}
            >
              <input
                type="text"
                placeholder="Parking Lot Name"
                value={newLot.lot_name}
                onChange={(e) =>
                  setNewLot({ ...newLot, lot_name: e.target.value })
                }
                required
              />

              <input
                type="text"
                placeholder="Address"
                value={newLot.address}
                onChange={(e) =>
                  setNewLot({ ...newLot, address: e.target.value })
                }
                required
              />

              <select
                value={newLot.lot_type}
                onChange={(e) =>
                  setNewLot({ ...newLot, lot_type: e.target.value })
                }
              >
                <option value="SURFACE">Surface</option>
                <option value="GARAGE">Garage</option>
                <option value="STREET">Street</option>
              </select>

              <input
                type="number"
                placeholder="Hourly Rate"
                min="0"
                step="0.01"
                value={newLot.hourly_rate}
                onChange={(e) =>
                  setNewLot({ ...newLot, hourly_rate: e.target.value })
                }
                required
              />

              <button type="submit">Save Parking Lot</button>
            </form>
          )}
        </div>
      )}

      {!loading && !error && view === "lots" && (
        <div className="parking-grid">      
          {lots.map((lot) => (
            <div className="parking-card" key={lot.lot_id}>
              <h2>{lot.lot_name}</h2>
              <p>Address: {lot.address}</p>
              <p>Type: {lot.lot_type}</p>
              <p>Hourly Rate: ${lot.hourly_rate.toFixed(2)}</p>

              <button
                onClick={() => {
                  setEditingLotId(lot.lot_id);
                  setEditLot({
                    lot_name: lot.lot_name,
                    address: lot.address,
                    lot_type: lot.lot_type,
                    hourly_rate: String(lot.hourly_rate)
                  });
                }}
              >
                Edit Parking Lot
              </button>

              {editingLotId === lot.lot_id && (
                <form
                  className="edit-lot-form"
                  onSubmit={async (e) => {
                    e.preventDefault();

                    try {
                      const response = await fetch(
                        `http://127.0.0.1:8000/api/lots/${lot.lot_id}`,
                        {
                          method: "PUT",
                          headers: {
                            "Content-Type": "application/json"
                          },
                          body: JSON.stringify({
                            ...editLot,
                            hourly_rate: Number(editLot.hourly_rate)
                          })
                        }
                      );

                      if (!response.ok) {
                        throw new Error("Failed to update parking lot");
                      }

                      alert("Parking lot updated successfully!");
                      setEditingLotId(null);
                      await fetchData("lots");
                    } catch {
                      alert("Error updating parking lot");
                    }
                  }}
                >
                  <input
                    type="text"
                    value={editLot.lot_name}
                    onChange={(e) =>
                      setEditLot({ ...editLot, lot_name: e.target.value })
                    }
                    required
                  />

                  <input
                    type="text"
                    value={editLot.address}
                    onChange={(e) =>
                      setEditLot({ ...editLot, address: e.target.value })
                    }
                    required
                  />

                  <select
                    value={editLot.lot_type}
                    onChange={(e) =>
                      setEditLot({ ...editLot, lot_type: e.target.value })
                    }
                  >
                    <option value="SURFACE">Surface</option>
                    <option value="GARAGE">Garage</option>
                    <option value="STREET">Street</option>
                  </select>

                  <input
                    type="number"
                    min="0"
                    step="0.01"
                    value={editLot.hourly_rate}
                    onChange={(e) =>
                      setEditLot({ ...editLot, hourly_rate: e.target.value })
                    }
                    required
                  />

                  <button type="submit">Save Changes</button>

                  
                  <button
                    type="button"
                    onClick={() => setEditingLotId(null)}
                  >
                    Cancel
                  </button>
                </form>
              )}

              <button
                className="delete-lot-button"
                onClick={async () => {
                  const confirmed = window.confirm(
                    `Are you sure you want to delete "${lot.lot_name}"?`
                  );

                  if (!confirmed) return;

                  try {
                    const response = await fetch(
                      `http://127.0.0.1:8000/api/lots/${lot.lot_id}`,
                      {
                        method: "DELETE"
                      }
                    );

                    if (!response.ok) {
                      const result = await response.json();
                      throw new Error(
                        result.detail || "Failed to delete parking lot"
                      );
                    }

                    alert("Parking lot deleted successfully!");
                    await fetchData("lots");
                  } catch (error) {
                    alert(
                      error instanceof Error
                        ? error.message
                        : "Error deleting parking lot"
                    );
                  }
                }}
              >
                Delete Parking Lot
              </button>
            </div>
          ))} 
        </div>
      )}
      
      {!loading && !error && view === "spaces" && (
        <>
          <div className="parking-grid spaces-grid">
            
          {spaces
            .filter((space) => {
              const matchesLot =
                selectedLot === "all" ||
                space.lot_id === Number(selectedLot);

              const search = spaceSearch.toLowerCase().trim();

              const matchesSearch =
                space.space_number.toLowerCase().includes(search) ||
                space.space_type.toLowerCase().includes(search);

              return matchesLot && matchesSearch;
            })
            .map((space) => (
                <div
                  className="parking-card"
                  key={`${space.lot_id}-${space.space_number}`}
                >
                  <h2>Space {space.space_number}</h2>
                  <p>Lot ID: {space.lot_id}</p>
                  <p>Level: {space.level_number}</p>
                  <p>Type: {space.space_type}</p>
                  <p>Status: {space.status}</p>
                  <p>
                    Covered: {space.is_covered === 1 ? "Yes" : "No"}
                  </p>
                </div>
              ))}
          </div>
        </>
      )}
      
      {!loading && !error && view === "sessions" && (
        <div className="parking-grid">
          {sessions
            .filter((session) => {
              const matchesStatus =
                selectedStatus === "all" ||
                session.status === selectedStatus;

              const search = sessionSearch.toLowerCase().trim();

              const matchesSearch =
                session.session_id.toString().includes(search) ||
                session.vehicle_id.toString().includes(search) ||
                session.space_number.toLowerCase().includes(search);

              return matchesStatus && matchesSearch;
            })
            .map((session) => (
              <div className="parking-card" key={session.session_id}>
                <h2>Session #{session.session_id}</h2>
                <p>Vehicle ID: {session.vehicle_id}</p>
                <p>Lot ID: {session.lot_id}</p>
                <p>Space: {session.space_number}</p>
                <p>Entry: {session.entry_time.replace("T", " ")}</p>
                <p>
                  Exit: {session.exit_time
                    ? session.exit_time.replace("T", " ")
                    : "Still Parked"}
                </p>
                <p>Status: {session.status}</p>
                <p>
                  Total Fee: {session.total_fee !== null
                    ? `$${session.total_fee.toFixed(2)}`
                    : "Not calculated"}
                </p>
              </div>
            ))}
        </div>
      )}

      {view === "queries" && (
        <div className="query-container">
          <h2>Database Queries</h2>
          <p>Select and execute a query from Assignment 5.</p>

          <div className="query-selector">
            <label htmlFor="query-select">Select Query</label>

            <select
              id="query-select"
              value={selectedQuery}
              onChange={(e) => {
                setSelectedQuery(e.target.value);
                setQueryResults([]);
                setQueryColumns([]);
                setQueryError("");
              }}
            >
              <option value="1">A1: Reservation vs. Actual Parking</option>
              <option value="2">A2: Daily Revenue Trend per Lot</option>
              <option value="3">A3: Driver Usage Segmentation</option>
              <option value="4">A4: Congestion Escalation</option>
              <option value="5">A5: Garage-Only Vehicles</option>
              <option value="6">A6: Declined Payments Timeline</option>
              <option value="7">A7: Peak-Hour Occupancy</option>
              <option value="8">A8: Parking Space Scorecard</option>
            </select>
          </div>

          <button onClick={executeQuery} disabled={queryLoading}>
            {queryLoading ? "Executing..." : "Execute Query"}
          </button>

          {queryError && <p>{queryError}</p>}

          {queryColumns.length > 0 && (
            <>
              <h3>Query Results ({queryResults.length} rows)</h3>

              <div style={{ overflowX: "auto" }}>
                <table className="query-table">
                  <thead>
                    <tr>
                      {queryColumns.map((column) => (
                        <th key={column}>
                          {column.replaceAll("_", " ")}
                        </th>
                      ))}
                    </tr>
                  </thead>

                  <tbody>
                    {queryResults.map((row, index) => (
                      <tr key={index}>
                        {queryColumns.map((column) => (
                          <td key={column}>
                            {row[column] == null
                              ? "—"
                              : String(row[column])}
                          </td>
                        ))}
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>

              {queryResults.length === 0 && (
                <p>No matching records found.</p>
              )}
            </>
          )}
        </div>
      )}
    </div>
  );
}

export default App;