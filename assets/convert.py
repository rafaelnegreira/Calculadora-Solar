import csv
import json

# Nome do arquivo de entrada (se for diferente, mude aqui)
arquivo_csv = 'assets/tilted_latitude_means_sedes-munic.csv'
arquivo_saida = 'dados_solar.json'

dados_export = {}

print("Iniciando conversão...")

try:
    # Abre o CSV (encoding 'latin1' é comum para arquivos do governo/CRESESB)
    with open(arquivo_csv, mode='r', encoding='utf-8') as f:
        reader = csv.DictReader(f, delimiter=';')
        
        for row in reader:
            estado = row['STATE']
            cidade = row['NAME']
            
            # Pega o valor anual e converte de Wh para kWh (dividir por 1000)
            try:
                irradiacao_wh = float(row['ANNUAL'])
                irradiacao_kwh = round(irradiacao_wh / 1000.0, 2)
            except ValueError:
                continue # Pula linhas com erro
            
            # Cria a estrutura: Estado -> Cidade -> Valor
            if estado not in dados_export:
                dados_export[estado] = {}
            
            dados_export[estado][cidade] = irradiacao_kwh

    # Salva o arquivo JSON final
    with open(arquivo_saida, 'w', encoding='utf-8') as f:
        json.dump(dados_export, f, ensure_ascii=False)
        
    print(f"Sucesso! Arquivo '{arquivo_saida}' criado.")
    print(f"Total de estados encontrados: {len(dados_export)}")

except FileNotFoundError:
    print(f"Erro: O arquivo '{arquivo_csv}' não foi encontrado na pasta.")
except Exception as e:
    print(f"Ocorreu um erro: {e}")