# Agent environment: toolchain image + this task's starting workspace (/work) and helper tools (/opt/task).
FROM rtlbench/sky130-eda:3.0.17-r1
COPY tools/ /opt/task/
COPY workspace/ /work/
RUN chown -R agent:agent /work && chmod -R a+rX,a-w /opt/task && chmod 755 /opt/task/bin/*
ENV PATH=/opt/task/bin:$PATH _OPENLANE_MAX_CORES=4
WORKDIR /work
