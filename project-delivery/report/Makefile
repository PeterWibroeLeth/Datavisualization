# Build the report:   make        (from project-delivery/report/)
# Rebuild on save:    make watch
# Remove build files: make clean
pdf:
	latexmk -pdf -auxdir=.build -emulate-aux-dir -interaction=nonstopmode -halt-on-error report.tex

watch:
	latexmk -pdf -pvc -auxdir=.build -emulate-aux-dir -interaction=nonstopmode report.tex

clean:
	rm -rf .build
