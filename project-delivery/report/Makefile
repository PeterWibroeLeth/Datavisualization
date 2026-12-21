# Build the report:   make        (from project-delivery/report/)
#                     also copies report.pdf to the dashboard's download (dashboard/www/manual.pdf)
# Rebuild on save:    make watch
# Remove build files: make clean
pdf:
	latexmk -pdf -auxdir=.build -emulate-aux-dir -interaction=nonstopmode -halt-on-error report.tex
	cp report.pdf ../../dashboard/www/manual.pdf

watch:
	latexmk -pdf -pvc -auxdir=.build -emulate-aux-dir -interaction=nonstopmode report.tex

clean:
	rm -rf .build
