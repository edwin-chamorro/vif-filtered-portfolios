function exportar_figura(fig, nombre_base)
% EXPORTAR_FIGURA Exports a figure at its final size for the article.
%   Creates nombre_base.pdf and nombre_base.eps (vector) and
%   nombre_base.tif (600 dpi). Creates the folder if it does not exist.
%   Requires MATLAB R2020a or later (exportgraphics).

carpeta = fileparts(nombre_base);
if ~isempty(carpeta) && ~exist(carpeta, 'dir')
    mkdir(carpeta);
end

% Size close to the final one (half text width in the rQUF2e template)
set(fig, 'Units', 'centimeters', 'Position', [2 2 9 8]);   % extra height for the legend above the axes
set(findall(fig, '-property', 'FontSize'), 'FontSize', 8);
set(findall(fig, 'Type', 'Legend'), 'FontSize', 6.5);   % compact legend

% PDF (vector): used by pdflatex to compile Art_QF.tex
exportgraphics(fig, [nombre_base '.pdf'], 'ContentType', 'vector');
% EPS (vector): uploaded to the journal as separate figure files
exportgraphics(fig, [nombre_base '.eps'], 'ContentType', 'vector');
% TIFF 600 dpi: raster backup in case the journal asks for it
exportgraphics(fig, [nombre_base '.tif'], 'Resolution', 600);
end