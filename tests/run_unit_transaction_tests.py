from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
shared = root / "shared/UnitSystem"

def module(name):
    return (shared / (name + ".luau")).read_text()

source = "local SummonPool = (function()\n" + module("SummonPool") + "\nend)()\n"
source += "local UnitFactory = (function()\n" + module("UnitFactory") + "\nend)()\n"
source += "local catalog = (function()\n" + module("UnitCatalog") + "\nend)()\n"
source += "local config = (function()\n" + (root / "Whole Game/Lobby/ServerScriptService/LobbyUnitServer/Config.luau").read_text() + "\nend)()\n"
transaction = module("SummonTransaction")
transaction = transaction.replace('local SummonPool = require(script.Parent:WaitForChild("SummonPool"))', '')
transaction = transaction.replace('local UnitFactory = require(script.Parent:WaitForChild("UnitFactory"))', '')
source += "local transaction = (function()\n" + transaction + "\nend)()\n"
source += (root / "tests/unit_transaction_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    test_file = Path(directory) / "test.luau"
    test_file.write_text(source)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(test_file)], check=True)
print("Unit summon transaction checks passed")
