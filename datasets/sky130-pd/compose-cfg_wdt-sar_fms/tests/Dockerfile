# Verifier image: toolchain image + grader + hidden files, readable by root only.
FROM rtlbench/sky130-eda:3.0.17-r1
COPY . /tests/
RUN chown -R root:root /tests && chmod -R go-rwx /tests
ENV _OPENLANE_MAX_CORES=4
