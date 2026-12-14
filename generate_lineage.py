
import json
import networkx as nx
import matplotlib.pyplot as plt
from pathlib import Path

# Project paths
manifest_path = Path("dbt_project/target/manifest.json")
output_path = Path("docs/lineage_graph.png")

# Load dbt manifest
with open(manifest_path, "r", encoding="utf-8") as file:
    manifest = json.load(file)

# Build directed lineage graph
graph = nx.DiGraph()

nodes = manifest.get("nodes", {})

for node_id, node in nodes.items():
    if node.get("resource_type") != "model":
        continue

    model_name = node.get("name", node_id)
    graph.add_node(model_name)

    for parent_id in node.get("depends_on", {}).get("nodes", []):
        parent = nodes.get(parent_id)

        if parent and parent.get("resource_type") == "model":
            graph.add_edge(parent.get("name", parent_id), model_name)

# Draw graph
plt.figure(figsize=(16, 10))

positions = nx.spring_layout(graph, seed=42, k=1.5)

nx.draw(
    graph,
    positions,
    with_labels=True,
    node_color="lightgreen",
    node_size=3000,
    font_size=8,
    font_weight="bold",
    arrows=True,
    arrowsize=20
)

plt.title("Retail Data Platform - DBT Model Lineage")
plt.axis("off")
plt.tight_layout()

# Save image
output_path.parent.mkdir(parents=True, exist_ok=True)
plt.savefig(output_path, dpi=300, bbox_inches="tight")
plt.close()

print(f"Lineage graph saved to: {output_path.resolve()}")
