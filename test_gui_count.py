import re
with open('tests/test_ui_contracts.luau', 'r') as f:
    content = f.read()

# Find MODAL_PANELS entries  
modal_pattern = re.compile(r'\[\"([^\"]+)\".*\]= true')
modals = modal_pattern.findall(content)
print("MODAL_PANELS has", len(modals), "entries:", modals[-5:])

# Count how many are in CLIENT_SOURCES  
client_start = content.find('CLIENT_UI_SOURCES')
if client_start != -1:
    end = min(len(content), client_start + 6000)
    block = content[client_start:end]
    
    # Extract files from CLIENT_UI_SOURCES table (which is assigned to CLIENT_SOURCES)
    client_pattern = re.compile(r'CLIENT_UI_SOURCES\s*=\s*\{([^}]*)\}')
    match = client_pattern.search(block)
    if match:
        clients_block = match.group(1)
        clients = []
        for line in clients_block.split('\n'):
            if 'local CLIENT_UI_SOURCES[' in line or '\"' in line and '.client.luau' in line:
                f = re.search(r'"([^"]+)\.client\.luau"', line)
                if f:
                    clients.append(f.group(1))
        print("\nCLIENT_SOURCES has", len(clients), "entries")
        
        # Check which SCREENGui files are NOT in CLIENT_SOURCES or not in MODAL_PANELS
        for mod in modals:
            if any(c == mod or c.endswith(mod) for c in clients):
                pass  # Found it
        
        # Find unique files in both
        set_modals = set(modals)
        set_clients = set(clients)
        common = set_modals & set_clients
        print(f"\nFiles in BOTH: {len(common)}")
    else:
        print("CLIENT_UI_SOURCES not found in this file")
