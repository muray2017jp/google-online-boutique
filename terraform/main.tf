# 1. アプリケーション専用の名前空間（Namespace）を作成
resource "kubernetes_namespace_v1" "boutique" {
  metadata {
    name = "online-boutique"
  }
}

# 2. ダウンロードしたYAMLファイルを読み込み、一分割ずつパースする
data "kubectl_file_documents" "boutique_manifests" {
  content = file("${path.module}/kubernetes-manifests.yaml")
}

# 3. YAML内のリソースをまとめてデプロイ
resource "kubectl_manifest" "online_boutique" {
  for_each  = data.kubectl_file_documents.boutique_manifests.manifests
  yaml_body = each.value
  
  # すべて上記で作成した専用のNamespaceにデプロイする
  override_namespace = kubernetes_namespace_v1.boutique.metadata[0].name
}

# 💡 ローカル環境用に、フロントエンドを外部公開する「NodePort」を追加で定義します
resource "kubernetes_service_v1" "frontend_nodeport" {
  metadata {
    name      = "frontend-nodeport"
    namespace = kubernetes_namespace_v1.boutique.metadata[0].name
  }
  spec {
    type = "NodePort"
    selector = {
      app = "frontend" # 公式YAML内のfrontendポッドを指すセレクタ
    }
    port {
      port        = 80
      target_port = 8080
      node_port   = 30085 # ブラウザからは http://<ノードのIP>:30080 でアクセス可能に
    }
  }
}