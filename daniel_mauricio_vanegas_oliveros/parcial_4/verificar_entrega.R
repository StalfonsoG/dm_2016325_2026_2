# verificar_entrega.R - Lista lo que falta antes de abrir el Pull Request.
#
#   Rscript verificar_entrega.R

for (f in c("texto.R", "revision.R")) suppressPackageStartupMessages(source(f, encoding = "UTF-8"))

problemas <- character()
anotar <- function(...) problemas <<- c(problemas, paste0(...))

# 1. Archivos que pide el enunciado.
for (a in c("app.R", "db.R", "scraper.R", "texto.R", "reconstruir.R", "productos.sqlite", "objetos/modelo_texto.rds",
            "taller_4.qmd", "docs/taller_4.html", "docs/index.html", "evaluacion_consultas.csv", "revision/pares.csv", "renv.lock",
            "README.md", "tests/test_taller4.R")) if (!file.exists(a)) anotar("Falta el archivo ", a)

# 2. Textos por completar.
for (a in c("README.md", "taller_4.qmd")) {
  l <- readLines(a, encoding = "UTF-8", warn = FALSE)
  # El informe escribe algunos avisos con código: esos dependen de los CSV.
  i <- grep("PENDIENTE", l); i <- i[!grepl("cat\\(|sprintf", l[i])]
  if (length(i) > 0) anotar(a, ": texto PENDIENTE en las líneas ", paste(i, collapse = ", "))
}

# 3. Revisión a mano.
r <- leer_revision("relevancia.csv"); p <- leer_revision("pares.csv"); a <- leer_revision("referencia_atributos.csv")
if (anyNA(r$relevante)) anotar("revision/relevancia.csv: ", sum(is.na(r$relevante)), " filas sin la columna relevante")
if (sum(!is.na(p$decision)) < 30) anotar("revision/pares.csv: hay ", sum(!is.na(p$decision)), " pares con decision; se piden al menos 30")
if (!all(a$revisado %in% 1)) anotar("revision/referencia_atributos.csv: ", sum(!a$revisado %in% 1), " filas sin revisado = 1")
e <- utils::read.csv("evaluacion_consultas.csv")
if (!identical(names(e), c("consulta", "estrategia", "posicion", "id_anuncio", "relevante"))) anotar("evaluacion_consultas.csv: columnas distintas a las pedidas")
if (anyNA(e$relevante) && !anyNA(r$relevante)) anotar("evaluacion_consultas.csv está desactualizado: ejecute Rscript reconstruir.R")

# 4. El informe debe ser posterior a la última revisión y reconstrucción.
if (file.exists("docs/taller_4.html") &&
    any(file.mtime(c("taller_4.qmd", "objetos/modelo_texto.rds", "revision/relevancia.csv", "revision/pares.csv")) > file.mtime("docs/taller_4.html")))
  anotar("docs/taller_4.html es más viejo que sus datos: ejecute quarto render")

# 5. Tamaños y credenciales.
todos <- list.files(".", recursive = TRUE, all.files = TRUE)
grandes <- todos[file.size(todos) > 100e6]
if (length(grandes) > 0) anotar("Archivos de más de 100 MB: ", paste(grandes, collapse = ", "))
if (any(grepl("^(\\.Renviron|rsconnect/)", todos))) message("Nota: hay .Renviron o rsconnect/ en la carpeta; .gitignore los excluye.")
cod <- grep("\\.(R|qmd|md)$", setdiff(todos, "desplegar.R"), value = TRUE)
if (any(vapply(cod, function(f) any(grepl("setAccountInfo\\(.*secret *= *[\"'][A-Za-z0-9+/]{10,}", readLines(f, warn = FALSE))), TRUE)))
  anotar("Hay una credencial de shinyapps.io escrita en el código")

if (length(problemas) == 0) {
  cat("Todo listo para el Pull Request.\n")
} else {
  cat("Falta por resolver:\n", paste0(" - ", problemas, "\n"), sep = "")
  if (!interactive()) quit(status = 1)
}
