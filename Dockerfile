FROM pandoc/extra:3.9

USER root

ENV PANDOC_DATA_DIR=/usr/local/share/pandoc
ENV TEXINPUTS=/usr/share/texmf-dist//:
RUN set -eux; \
    apk add --no-cache texlive-most; \
    mkdir -p /opt/texlive/texdir/texmf-dist/tex/latex; \
    ln -s /usr/share/texmf-dist/tex/latex/mathtools /opt/texlive/texdir/texmf-dist/tex/latex/mathtools; \
    ln -s /usr/share/texmf-dist/tex/latex/newunicodechar /opt/texlive/texdir/texmf-dist/tex/latex/newunicodechar; \
    /opt/texlive/texdir/bin/default/mktexlsr /opt/texlive/texdir/texmf-dist;
   

WORKDIR /app

COPY header.tex pdf-fixes.lua vscode-light.theme /app/
COPY docker-entrypoint.sh /usr/local/bin/render-pdf

RUN chmod +x /usr/local/bin/render-pdf

ENTRYPOINT ["/usr/local/bin/render-pdf"]
