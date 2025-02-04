# Coding Theory

Klaidas taisantys kodai · Java, LaTeX

Error-correcting codes with a JavaFX interface.

<details>
<summary><b>Dalyko aprašas</b></summary>

[Official PDF on vu.lt](https://www.vu.lt/ind/files/am%24lpd_adm_app.public_view_lpd_sandasp_sarasas_id=A9E73EE73FD78D29F9DE49665D0A92FD9E511145A9BC98E3.pdf). It may be older than the current course. VU lists it as "Kodavimo teorija".

</details>

| Folder | Content |
| --- | --- |
| [src](src) | Program |
| [report](report) | Report |
| [docs](docs) | Documents |

- Download JavaFX 21 from [here](https://gluonhq.com/products/javafx/)
- Extract the downloaded file
- Set the path of the extracted folder in the `pom.xml` file
```xml
    <javafx.path>path/to/javafx-sdk-21</javafx.path>
```

## Compile && Run
#### Compile
```bash
    mvn clean compile package
```
#### Run
```bash
    mvn exec:java
```

#### Run .jar with UI
```bash
    java -jar target/coding-theory-1.0.jar ui
```

#### Run .jar without UI

```bash
    java -jar target/coding-theory-1.0.jar   
```
