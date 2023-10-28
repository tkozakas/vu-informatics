# Database Management Systems

Duomenų bazių valdymo sistemos · SQL, Java

PostgreSQL labs.

| Folder | Content |
| --- | --- |
| [lab1-sql-queries](lab1-sql-queries) | Five queries over a library schema |
| [lab2-car-rental/design](lab2-car-rental/design) | ER diagram and model |
| [lab2-car-rental/app](lab2-car-rental/app) | Car rental command line app, JDBC |

### Download postgres and docker
```bash
    sudo pacman -S postgresql docker docker-compose
```  

### Setup docker
```bash
    sudo systemctl enable --now docker
    sudo docker compose up -d
```  

### Connect to database
```bash
    PGPASSWORD=password psql -h localhost -p 5432 -d postgres -U postgres
```
