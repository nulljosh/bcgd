# Doorstock dashboard

Vite + React 19 stock and jobs dashboard for Best Choice Garage Doors. Live at bcgd-dashboard.jaybulb.com (deploy steps in `../CLAUDE.md`).

- `src/App.jsx`: routing, state, the dashboard view
- `src/components/`: `AuthGate`, `PartList`/`PartForm`, `JobList`/`JobForm`, `HistoryLog`, `Settings`, `Logo`
- `src/lib/`: storage (localStorage CRUD, history, IDs) and Supabase

```bash
npm install && npm run dev   # :5180
npm run build
```

## Rules

- Parts and jobs live in localStorage (`garage_parts`, `garage_history`); auth and leads in Supabase
- No emojis, gradients or drop shadows
- Spring physics on interactive elements: `cubic-bezier(0.34, 1.56, 0.64, 1)`
