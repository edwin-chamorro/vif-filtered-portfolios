
% 1. Obtener la ruta del directorio actual donde estás posicionado
rutaRaiz = fileparts(fileparts(mfilename('fullpath')));  % project root
cd(rutaRaiz);

% 2. Definir las subcarpetas con rutas dinámicas
rutaRaw = fullfile(rutaRaiz, '01_Datos', 'Raw');
rutaProcessed = fullfile(rutaRaiz, '01_Datos', 'Processed');
rutaOriginalDatos = fullfile(rutaRaiz, 'Datos'); 

% Crear carpetas de destino si aún no existen
if ~exist(rutaRaw, 'dir'), mkdir(rutaRaw); end
if ~exist(rutaProcessed, 'dir'), mkdir(rutaProcessed); end

% 3. Mover los CSVs desde la carpeta original 'Datos' hacia '01_Datos/Raw'
if exist(rutaOriginalDatos, 'dir')
    archivosCSVOriginales = dir(fullfile(rutaOriginalDatos, '*.csv'));
    for k = 1:length(archivosCSVOriginales)
        movefile(fullfile(archivosCSVOriginales(k).folder, archivosCSVOriginales(k).name), rutaRaw);
    end
end
% Parámetros de filtrado
fechaInicio = 196307; % Julio 1963
fechaFin    = 202607; % Julio 2026

archivos = { ...
    '6_Portfolios_2x3.csv', ...
    '10_Industry_Portfolios.csv', ...
    '25_Portfolios_5x5.csv', ...
    '48_Industry_Portfolios.csv', ...
    '100_Portfolios_10x10.csv' ...
    '100_Portfolios_ME_INV_10x10.csv'
};

for k = 1:length(archivos)
    nombreArchivo = archivos{k};
    rutaRaw = fullfile('01_Datos', 'Raw', nombreArchivo);
    
    fid = fopen(rutaRaw, 'r');
    if fid == -1
        warning('No se pudo abrir: %s', rutaRaw);
        continue;
    end
    
    lineasDatos = {};
    encabezados = {};
    leyendoBloqueMensual = false;
    
    while ~feof(fid)
        linea = strtrim(fgetl(fid));
        
        if isempty(linea)
            if leyendoBloqueMensual
                % Al encontrar una línea en blanco tras haber leído retornos mensuales, detiene la lectura
                break; 
            end
            continue;
        end
        
        partes = strsplit(linea, ',');
        primerCampo = strtrim(partes{1});
        
        % Detectar si el primer campo es una fecha mensual YYYYMM (exactamente 6 dígitos numéricos)
        esFechaMensual = (length(primerCampo) == 6) && ~isnan(str2double(primerCampo));
        
        if esFechaMensual
            leyendoBloqueMensual = true;
            lineasDatos{end+1} = partes; %#ok<SAGROW>
        else
            if leyendoBloqueMensual
                % Si ya estábamos leyendo el bloque mensual y encontramos una fila sin fecha YYYYMM, finaliza
                break;
            elseif contains(linea, ',')
                % Guardar última línea de texto previa a los datos como posibles encabezados
                encabezados = partes;
            end
        end
    end
    fclose(fid);
    
    if isempty(lineasDatos)
        warning('No se encontraron retornos mensuales en %s', nombreArchivo);
        continue;
    end
    
    % Convertir a matriz numérica
    numFilas = length(lineasDatos);
    numCol = length(lineasDatos{1});
    matrizNum = NaN(numFilas, numCol);
    
    for i = 1:numFilas
        for j = 1:numCol
            if j <= length(lineasDatos{i})
                val = str2double(strtrim(lineasDatos{i}{j}));
                if ~isnan(val)
                    matrizNum(i, j) = val;
                end
            end
        end
    end
    
    % Filtrar rango de fechas (196307 a 202607)
    vectorFechas = matrizNum(:, 1);
    idxFiltro = (vectorFechas >= fechaInicio) & (vectorFechas <= fechaFin);
    matrizRango = matrizNum(idxFiltro, :);
    
    % Reemplazar códigos de error (-99.99, -999) por NaN y remover filas incompletas
    matrizRetornos = matrizRango(:, 2:end);
    matrizRetornos(matrizRetornos == -99.99 | matrizRetornos == -999) = NaN;
    
    filasCompletas = ~any(isnan(matrizRetornos), 2);
    matrizLimpia = matrizRango(filasCompletas, :);
    
    % Formatear nombres de columnas
    if isempty(encabezados) || length(encabezados) < numCol
        nombresVars = [{'Date'}, arrayfun(@(x) sprintf('Asset_%d', x), 1:(numCol-1), 'UniformOutput', false)];
    else
        nombresVars = cellfun(@strtrim, encabezados(1:numCol), 'UniformOutput', false);
        nombresVars{1} = 'Date';
        nombresVars = matlab.lang.makeValidName(nombresVars, 'ReplacementStyle', 'delete');
    end
    
    % Crear tabla final y guardar
    tablaOptima = array2table(matrizLimpia, 'VariableNames', nombresVars);
    [~, baseNombre, ~] = fileparts(nombreArchivo);
    
    save(fullfile('01_Datos', 'Processed', [baseNombre '_Clean.mat']), 'tablaOptima');
    writetable(tablaOptima, fullfile('01_Datos', 'Processed', [baseNombre '_Clean.csv']));
end

fprintf('\nExtracción de retornos mensuales completada.\n');
