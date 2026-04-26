# Optional: container for reviewers / local Docker demo.
# Build:  docker build -t movierec .
# Run:    docker run --rm -p 3838:3838 \
#           -e SF_SERVER=... -e SF_USER=... -e SF_PWD=... \
#           -e SF_DATABASE=MOVIELENS_DB -e SF_SCHEMA=RAW \
#           -e SF_WAREHOUSE=COMPUTE_WH -e SF_ROLE=ACCOUNTADMIN \
#           movierec
# Then open http://localhost:3838/movierec/

FROM rocker/shiny:4.3.0

# Snowflake ODBC driver
RUN apt-get update && \
    apt-get install -y unixodbc unixodbc-dev curl && \
    curl -O https://sfc-repo.snowflakecomputing.com/odbc/linux/latest/snowflake-odbc.deb && \
    (dpkg -i snowflake-odbc.deb || apt-get install -fy) && \
    rm snowflake-odbc.deb && \
    rm -rf /var/lib/apt/lists/*

# R packages
RUN R -e "install.packages(c( \
      'DBI','odbc','dplyr','dbplyr','tidyr','recommenderlab','Matrix', \
      'shiny','bslib','shinydashboard','DT','plotly','ggplot2','memoise', \
      'shinycssloaders' \
    ), repos = 'https://cloud.r-project.org')"

COPY . /srv/shiny-server/movierec/

EXPOSE 3838
CMD ["/usr/bin/shiny-server"]
