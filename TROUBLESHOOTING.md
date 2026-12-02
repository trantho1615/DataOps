# Troubleshooting Guide

## Error: "Failed to compute cache key" in Airflow

### Error Message
```
failed to solve: failed to compute cache key: failed to calculate checksum of ref 4cecef4a-37b6-49a4-949a-884ef834a77: /dbt/: not found
```

### Common Causes
1. **Missing Directory Structure**
   - The DBT directory is not properly mounted in the Airflow container
   - Directory permissions issues on the new computer
   - Incorrect file paths in docker-compose.yml

2. **Docker Volume Issues**
   - Volumes not properly created
   - Cached volumes from previous runs
   - Permission conflicts between host and container

3. **File System Differences**
   - Windows host paths (backslashes) vs Linux container paths (forward slashes)
   - Case sensitivity differences
   - Line ending differences (CRLF vs LF)

### Step-by-Step Solutions

1. **Clean Docker Environment First**
```bash
# Stop all containers
docker-compose down

# Remove all volumes
docker-compose down -v

# Clean Docker cache
docker system prune -a

# Remove any existing volumes
docker volume prune
```

2. **Check Directory Structure**
```powershell
# Ensure these directories exist
New-Item -ItemType Directory -Path ./dbt, ./airflow/dags, ./airflow/logs, ./airflow/plugins -Force
```

3. **Fix Permissions**
```powershell
# Run PowerShell as Administrator
icacls * /reset
icacls * /grant Everyone:F /t
```

4. **Verify docker-compose.yml Volume Mappings**
```yaml
services:
  airflow-webserver:
    volumes:
      - ./dbt:/opt/airflow/dbt
      - ./airflow/dags:/opt/airflow/dags
      - ./airflow/logs:/opt/airflow/logs
      - ./airflow/plugins:/opt/airflow/plugins

  dbt:
    volumes:
      - ./dbt:/dbt
```

5. **Rebuild and Start Services**
```bash
# Rebuild all containers
docker-compose build --no-cache

# Start services
docker-compose up -d
```

### Prevention Steps for Future Deployments

1. **Directory Structure Check**
```
project_root/
├── airflow/
│   ├── dags/
│   ├── logs/
│   └── plugins/
├── dbt/
│   ├── models/
│   └── profiles.yml
└── docker-compose.yml
```

2. **File Permission Requirements**
- Ensure your Windows user has read/write access to the project folder
- Make sure Docker Desktop file sharing includes the drive where the project lives

3. **Docker Configuration Best Practices**
- Use relative paths in volume mappings
- Avoid hardcoded absolute paths
- Use consistent naming for volumes

4. **Windows Compatibility**
- Use forward slashes (/) in docker-compose.yml paths
- Keep line endings LF for `.sh` files (`git config core.autocrlf input`), since CRLF breaks scripts in Linux containers
- Use lowercase for file and directory names

### Quick Verification Steps

1. **Check Container Status**
```bash
docker-compose ps
```

2. **Verify Volume Mounts**
```bash
docker-compose exec airflow-webserver ls -la /opt/airflow/dbt
```

3. **Check Logs**
```bash
docker-compose logs airflow-webserver
```

### Additional Considerations

1. **System Requirements**
- Ensure Docker Desktop has sufficient resources allocated
- Minimum 4GB RAM recommended
- Adequate disk space for volumes

2. **Network Configuration**
- Check if required ports are available
- Verify no firewall blocking
- Ensure Docker network driver is working

3. **Version Compatibility**
- Docker version compatibility
- Docker Compose version
- Host OS compatibility

### When Nothing Else Works

1. **Complete Reset**
```bash
# Stop and remove everything
docker-compose down -v
docker system prune -a --volumes

# Remove project directory
rm -rf ./project_directory

# Clone/copy fresh project
git clone <project_repo> or copy fresh files

# Follow setup guide from scratch
```

2. **Verify System Requirements**
- Check Docker Desktop settings
- Verify system resources
- Update Docker if needed

3. **Contact Support**
- Check project documentation
- Review issue tracker
- Consult with team members 

---

## Quick reference: common errors in this project

Search by the exact error message in the first column.

| Error | Cause | Fix |
|---|---|---|
| `Login failed for user 'dbt_user'` | The password in `.env` differs from the login password | `ALTER LOGIN dbt_user WITH PASSWORD = '...'` or edit `.env`, then `docker compose up -d --force-recreate dbt airflow-webserver airflow-scheduler` |
| `Env var required but not provided: 'DBT_SERVER'` | The container has not loaded `.env` | `--force-recreate` as above |
| `Invalid column name 'CustomerID'` | An old model still uses PascalCase names | Use the snake_case Bronze column names (`customer_id`) |
| `'dbt_utils' is undefined` | `dbt deps` has not been run | `docker compose exec dbt dbt deps` |
| `Incorrect syntax near '...'` during `dbt run` | Missing comma between two columns in a `select` | Open the compiled SQL in `dbt/target/compiled/` at the reported line |
| Test error `4511 ... no column name was specified` | dbt-sqlserver wraps tests in a view, so every column needs a name | Keep the macro `dbt/macros/sqlserver__test_expression_is_true.sql` (already in the repo) |
| Freshness `ERROR` | Threshold is smaller than the data age | Measure `MAX(ModifiedDate)` of the source table and adjust the threshold in `src_adventureworks.yml` |
| Airflow task: `docker: permission denied ... docker.sock` | The airflow user cannot access the Docker socket | Docker Desktop → Settings → Resources → WSL integration, then restart Docker Desktop |
| Airflow task: `Error: No such container` | The dbt container is not running | `docker compose up -d dbt` |
| DAG does not appear in the UI | Python import error | `docker compose exec airflow-scheduler airflow dags list-import-errors` |
| Triggered run is not visible in the Grid | The Grid orders runs by schedule and is filtered | Set the Run Types filter to `manual` |
| VS Code cannot connect | Wrong server name | Use `localhost,1433` (comma) and Trust server certificate = True |
| CI: `restore failed` | Downloading the `.bak` failed during the image build | Re-run the job; check the SQL Server setup step log |
| CI: sqlfluff/black fails | Code style issues (most common: missing newline at end of file) | `sqlfluff fix dbt/models dbt/tests`, `black airflow/dags scripts`, then commit |
| `$'\r': command not found` when running `.sh` | The file has CRLF line endings | The repo has `.gitattributes`; run `git add --renormalize .` |
| GitGuardian reports a secret in a PR | An old commit contains a password | Rotate the leaked password; do not force-push to rewrite history. This check is not required for merging |
| Deployments shows `development` red after the rollback drill | GitHub shows the latest deployment per environment | Redeploy: `gh workflow run deploy.yml --ref develop -f environment=development` |
| **Run workflow** button is missing | The workflow file is not on the default branch `main` | Merge a release into `main` first |
| Manual production deploy is rejected | The `production` environment only accepts the `main` branch | Run with `--ref main` |
