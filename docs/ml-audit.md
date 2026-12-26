# Auditoría de modelos para SocialBridge AI

13 de diciembre de 2026 · [trevolcanm10/g7-riesgo-ansiedad-social, rama prueba/integracion-apim](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/tree/prueba/integracion-apim) · [Revisión fijada 606088015ecd358081e7b415226740ee0d941498](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/tree/606088015ecd358081e7b415226740ee0d941498)

**Decisión actual.** Wellbeing dispone de inferencia local opcional, desactivada por defecto. Falta acreditar el origen de los datos de entrenamiento y la validez del modelo. La regresión logística queda reservada para Planner.

**Autoría declarada (26 de diciembre de 2026).** El responsable del repositorio declara haber entrenado ambos modelos. Esta declaración no añade información verificable sobre los datos de entrenamiento, las métricas ni la licencia de redistribución.

## Actualización del 13 de diciembre de 2026 · verificación local

Los dos archivos locales coinciden con los identificadores de blob Git de la tabla original. Los siguientes SHA-256 se calcularon localmente. No constituyen una firma del productor ni prueban el origen de los datos.

| Ruta local | SHA-256 |
|---|---|
| `backend/modules/wellbeing/artifacts/xgboost_risk.ubj` | `8ddc45656c07823b30cf183e770373f18e4c1450322383549c12d77a2a3f02c1` |
| `backend/modules/planner/artifacts/modelo_carga_academica.joblib` | `062d6d24f487d1d9cf8981acdf35c40ba4c61b83cf34675ac8d6140d0ccc9c14` |

**Alcance de la publicación.** El responsable del repositorio declara haber entrenado ambos modelos y autoriza conservarlos versionados en SocialBridge AI. Se versionan sin modificaciones el UBJ de Wellbeing y el Joblib de Planner, con los mismos identificadores de blob que la revisión fijada; ambos llegan con una clonación limpia. El código del predictor externo queda fuera. La autoría declarada no acredita una licencia general de redistribución, titularidad de los datos de entrenamiento ni autorización de uso en producción. La inferencia experimental de Wellbeing se limita al modo demo y permanece desactivada por defecto.

**Entorno verificado.** Windows, Python 3.12.3 y [dependencias opcionales](../backend/requirements-ml.txt) con las cinco versiones de Wellbeing de la tabla de entorno. Las importaciones y `pip check` pasaron. La carga local confirmó siete nombres en orden, objetivo binario logístico y clases 0 y 1. El significado de la clase 0 proviene del predictor anterior. Falta corroborarlo con la documentación del entrenamiento.

**Paridad.** La [prueba](../backend/tests/test_wellbeing_ml.py) utilizó el mismo UBJ para ambos adaptadores. Se verificaron dos archivos de la revisión fijada antes de ejecutarlos desde una carpeta temporal.

| Archivo bajo `services/prediction-ml/` | Blob Git |
|---|---|
| `src/domain/risk.py` | `3c2886c8fc18bba285bd0c891ac5fab47b7858da` |
| `src/infrastructure/xgboost_predictor.py` | `90d0bb0d280a2578bb167ce65abae47f208bdd3f` |

Coincidieron 32 casos sintéticos, dos con los límites inferiores o superiores y 30 generados con semilla 20261213. Se compararon P(0) con tolerancia absoluta de 1e-7, nivel, nombres y orden de los tres factores, dirección y contribuciones con tolerancia absoluta de 1e-6. Los límites 0.35 y 0.70 se probaron también por separado. Si SHAP falla, se conserva la predicción con factores nulos. Si falla el modelo se conservan los indicadores y la orientación privada aplicable.

La comparación no valida métricas predictivas, calibración, equidad, población objetivo ni el antiguo ensamble. No se entrenó ningún modelo.

### Integración local de Planner

El [adaptador](../backend/modules/planner/workload.py) comprobó el SHA-256 del Joblib versionado antes de deserializar esos mismos bytes. Se verificaron las diez columnas en orden y las clases internas ALTA, BAJA y MODERADA. El entorno compartido usa scikit-learn 1.8.0 y Joblib 1.5.3. Wellbeing conservó la paridad de probabilidad, nivel y SHAP en los 32 casos sintéticos con ese entorno. Las versiones externas de la tabla inferior son referencias históricas.

La [API de Planner](planner.md) sigue la ventana del calendario original en hora de Lima, conserva las duraciones desconocidas y separa la regla local por horas de las probabilidades del modelo. El archivo Joblib está versionado en Git y su SHA-256 se verifica antes de deserializarlo.

## Evidencia y límites de la revisión estática inicial

Se consultaron en modo de lectura el árbol Git completo, el historial por ruta, los contratos, el código de consumo, las pruebas y los informes. No se descargaron ni deserializaron los modelos, no se ejecutó código del repositorio externo y no se entrenó nada. Las clases, versiones y métricas descritas son las declaradas en esas fuentes. No se inspeccionaron los atributos internos ni se reprodujeron las métricas.

| Artefacto en la revisión auditada | Bytes | Identificador Git del blob |
|---|---:|---|
| [services/prediction-ml/src/infrastructure/models/xgboost_risk.ubj](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/src/infrastructure/models/xgboost_risk.ubj) | 397679 | `3d0a2ef4767330c60a521e13b6d04dc444933061` |
| [services/academic-agenda/src/infrastructure/models/modelo_carga_academica.joblib](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/src/infrastructure/models/modelo_carga_academica.joblib) | 2721 | `4c8b43b3dbdfdf8ae6707728a91ee7d95ef57f89` |

Los dos blobs coinciden con los de la [revisión del 17 de noviembre](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/commit/4acfed2f58cd5a35fed1b1505345f48af13d1f28). El historial de Agenda incluye una [versión previa](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/commit/5195903e3e413fb77f391c7b3e822cefdb75a685). El identificador Git permite rastrear el objeto. Para autorizar una entrega hace falta un manifiesto del titular que vincule SHA-256, versión, datos, código de entrenamiento y evaluación con cada archivo.

**Licencia.** GitHub devuelve `license: null` en los [metadatos del repositorio](https://api.github.com/repos/trevolcanm10/g7-riesgo-ansiedad-social). En el [árbol de la rama auditada](https://api.github.com/repos/trevolcanm10/g7-riesgo-ansiedad-social/git/trees/606088015ecd358081e7b415226740ee0d941498?recursive=1) no aparece un archivo de licencia ni se encontró una concesión específica para los pesos en los documentos de ambos servicios. La publicación en GitHub por sí sola no acredita derechos de reutilización ([guía de GitHub](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository)). Conforme a [AGENTS.md](../AGENTS.md), obtener permiso explícito del titular para cada artefacto, su conversión, integración y distribución prevista, incluida una imagen de contenedor si corresponde. Verificar también derechos sobre los datos de origen. Las licencias de las bibliotecas no resuelven estos permisos.

## Wellbeing · xgboost_risk.ubj

**Procedencia.** En la [revisión anterior](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/tree/88fdc14e5a8760a662010ed83b64dff6580dcd84/services/prediction-ml/src/infrastructure/models) figura `xgboost_weighted_model.pkl` junto a otros cuatro modelos. El [README del servicio](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/README.md#L129-L141) describe una conversión a UBJ y una coincidencia de probabilidades dentro de 1e-7 en un ejemplo. No acredita por sí sola la cadena de conversión completa. Faltan el conjunto original, su licencia, la definición reproducible de la etiqueta, el preprocesamiento y la partición evaluada. **El origen de los datos de entrenamiento sigue sin verificarse.**

**Contrato.** Se comparó el [catálogo local 2.0.0](../backend/modules/wellbeing/catalog.json) con el [adaptador](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/src/infrastructure/xgboost_predictor.py#L10-L55) y el [validador](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/src/presentation/validation.py). Las siete columnas del DataFrame y su orden coinciden con `ordered_features`.

| Posición | Columna de modelo | Campo HTTP externo | Rango inclusivo |
|---:|---|---|---|
| 1 | PHQ9 | phq9_score | 0–27 |
| 2 | GAD7 | gad7_score | 0–21 |
| 3 | OnlineStress | online_stress | 1–10 |
| 4 | FinancialStress | financial_stress | 1–10 |
| 5 | ExerciseFreq | exercise_freq | 0–7 |
| 6 | SocialActivity | social_activity | 0–10 |
| 7 | SleepHours | sleep_hours | 3–10 |

El [POST /predict](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/openapi/prediction-ml.yaml#L90-L120) exige 15 números finitos. También coinciden los rangos de GPA, FamilySupport, ScreenTime, AcademicStress, DietQuality, SelfEfficacy, PeerRelationship y SleepQuality, que quedan fuera del vector de inferencia. La API remota acepta decimales y ejemplifica [7.5 horas](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/openapi/prediction-ml.yaml#L25-L32). SocialBridge exige enteros salvo GPA. Mantener la validación local, comprobar las unidades y evaluar el efecto de esta diferencia sin redondeos implícitos. Usar los totales de los cuestionarios, nunca las 29 respuestas ni el valor individual del ítem 9.

**Clases y salida.** El adaptador espera `XGBClassifier` binario con clases {0, 1}. Interpreta **0 como riesgo** y 1 como complemento. Comprobar esta semántica contra el diccionario de etiquetas del entrenamiento. Localizar el índice de 0 en `classes_`, verificar forma 1 × 2, valores finitos en [0, 1] y suma unitaria. Los [niveles](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/src/domain/risk.py#L20-L27) son una regla posterior sobre P(0): BAJO por debajo de 0.35, MEDIO entre 0.35 y 0.70 inclusive, ALTO por encima de 0.70. No hay validación de esos umbrales para SocialBridge.

**Explicación.** El [adaptador SHAP](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/src/infrastructure/xgboost_predictor.py#L57-L89) invierte el signo de la base y de las contribuciones del margen de clase 1. Comprueba que la sigmoide de la suma completa reconstruya P(0) y después muestra los tres factores de mayor magnitud, en log-odds. Validar forma y orientación antes de publicar explicaciones. Si falla la comprobación, omitir SHAP. No interpretar factores como porcentajes ni causas.

**Métricas.** No se encontró una evaluación trazable de AUC, recall, F1 o calibración del UBJ. Las [pruebas del adaptador](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/tests/test_xgboost_predictor.py#L58-L97) comprueban inferencia y explicación. La equivalencia de conversión y las pruebas funcionales no miden precisión. El [documento de alcance experimental](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/docs/Estado_del_Arte_Riesgo_Agenda.md#L19-L24) reconoce la falta de validación local. Solicitar distribución de clases, separación entre entrenamiento y prueba, controles de fuga, matriz de confusión, métricas por clase y calibración para la clase 0 antes de valorar los umbrales.

## Planner · modelo_carga_academica.joblib

**Procedencia.** El [generador y entrenamiento](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/ml/train.py#L25-L112), el [informe](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/ml/evaluation.json) y el Joblib conservan los mismos blobs desde la revisión de noviembre. El entrenamiento documentado genera 1800 calendarios sintéticos de siete días con hasta 24 actividades, semilla 20261117 y partición estratificada de 1350 para entrenamiento y 450 para prueba. El proceso aplica imputación por mediana, estandarización y regresión logística con máximo de 2000 iteraciones. El informe carece de una huella del binario que permita acreditar de manera independiente qué ejecución lo produjo.

**Contrato 1.0.** El [contrato de columnas](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/src/infrastructure/models/contrato_modelo_agenda.json) y la [API de clasificación semanal](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/openapi/academic-agenda.yaml#L157-L184) definen diez entradas numéricas, exclusivamente de agenda. Este es el orden para el DataFrame.

| Posición | Campo | Cálculo esperado |
|---:|---|---|
| 1 | horas_totales | Suma de horas conocidas pendientes |
| 2 | num_actividades | Actividades pendientes de la semana |
| 3 | num_examenes | Exámenes pendientes |
| 4 | num_entregas | Tareas y proyectos pendientes |
| 5 | num_urgentes_48h | Pendientes próximos según la ventana acordada |
| 6 | num_prioridad_alta | Pendientes de prioridad alta |
| 7 | dias_con_actividades | Días distintos con pendientes, de 0 a 7 |
| 8 | max_horas_dia | Máximo diario de horas conocidas, cero si faltan todas |
| 9 | concentracion_3dias | Fracción de horas en los tres días de mayor carga, cero si el total es cero |
| 10 | num_sin_duracion | Pendientes sin duración válida |

**Diferencias que resolver.** El [cliente de referencia](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/frontend/lib/domain/services/calcular_carga_semanal.dart#L76-L134) usa la semana local de lunes a domingo, excluye actividades completadas y compara fechas a medianoche con la hora actual más 48 horas. Puede contar tres fechas. El generador cuenta los dos primeros días de la semana. Además, el [repositorio remoto de agenda](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/frontend/lib/data/repositories/agenda_remote_repository.dart#L115-L140) convierte una duración ausente en cero al enviar, perdiendo la distinción entre duración desconocida y cero horas. Fijar zona horaria, fecha de referencia, límites de la ventana, tipos de entrega y tratamiento de ausencias antes de validar equivalencia. Probar semanas vacías, cambio de semana, 48 horas exactas y cargas fuera del rango generado.

**Clases.** El generador suma horas totales, 1.5 por actividad urgente y 0.7 por actividad de prioridad alta. Asigna BAJA si el resultado es menor que 10, MODERADA desde 10 hasta antes de 20 y ALTA desde 20. Es la regla de etiquetado, no la frontera exacta aprendida. El [adaptador](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/src/infrastructure/models/ml_predictor.py#L84-L139) consulta `classes_` para asignar probabilidades a las etiquetas. No asumir el orden interno del archivo. Mapear BAJA, MODERADA y ALTA a ligera, moderada e intensa en Planner.

**F1 publicada en la [evaluación sintética](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/ml/evaluation.json#L1-L25)**

| Método | Macro | BAJA | MODERADA | ALTA |
|---|---:|---:|---:|---:|
| Regresión logística | 0.974834 | 0.967742 | 0.974943 | 0.981818 |
| Conteo de actividades | 0.607524 | 0.706977 | 0.679842 | 0.435754 |

El comparador usa cortes de 5 y 10 actividades. La F1 mide la reproducción de etiquetas generadas a partir de las propias entradas. No demuestra utilidad con estudiantes reales. Comparar también con aplicar directamente la regla que genera las etiquetas antes de justificar un modelo.

## Entorno y condiciones para integrar

| Dependencia | [Wellbeing externo](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/requirements.txt) | [Agenda externa](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/requirements.txt) |
|---|---|---|
| Python documentado | 3.12 | 3.12 |
| NumPy / pandas | 2.0.0 / 3.0.1 | 2.0.0 / 3.0.1 |
| scikit-learn | 1.6.1 | 1.8.0 |
| XGBoost / SHAP | 3.3.0 / 0.50.0 | Sin requisito directo |
| joblib | Sin versión directa fijada | 1.5.3 |

Fuentes de Python: [predicción](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/prediction-ml/README.md#L1-L4) y [entrenamiento de agenda](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/services/academic-agenda/ml/README.md#L11-L31). Son versiones declaradas de los servicios. La versión de entrenamiento original del UBJ sigue pendiente. SocialBridge admite Python 3.11+ y su [entorno base](../backend/requirements.txt) no fija bibliotecas ML.

1. **Autorización y trazabilidad.** Exigir permisos, manifiesto y evidencia vinculada a cada archivo. Revisar cualquier cambio de hash. Mantener versionados solo los dos binarios autorizados; no incorporar otros binarios ni habilitar su carga sin aprobación.
2. **Compatibilidad.** Mantener las [versiones compartidas verificadas](../backend/requirements-ml.txt) y repetir las pruebas de ambos modelos ante cambios del entorno.
3. **Carga segura.** Joblib utiliza pickle y puede ejecutar código al cargar. Exigir origen confiable y verificar la huella antes de deserializar. Para UBJ usar el cargador nativo de XGBoost solo con archivos autorizados y verificables. Consultar [persistencia de scikit-learn](https://scikit-learn.org/stable/model_persistence.html) y [formatos de XGBoost](https://xgboost.readthedocs.io/en/stable/tutorials/saving_model.html).
4. **Adaptación local.** El [adaptador opcional de Wellbeing](../backend/modules/wellbeing/inference.py) usa el orden auditado y devuelve el contrato descrito en [Wellbeing](wellbeing.md). Mantener Gemini independiente y sin transferencias de datos por defecto. [Planner](planner.md) calcula la carga semanal por usuario exclusivamente con datos de agenda.
5. **Aceptación.** Solicitar casos sintéticos de referencia con resultados esperados del productor. Verificar nombres, orden, clases, límites, probabilidades y paridad de explicación. Para Planner validar agregación y aislamiento entre usuarios. Ante ausencia o fallo, conservar el cálculo local de [indicadores](wellbeing.md) y la agenda sin predicciones simuladas ni decisiones clínicas o institucionales. Inclusion sigue independiente según el [alcance](scope.md).
