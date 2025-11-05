# WeChat Pay Ruby SDK

Ruby的微信支付 SDK，基于官方php sdk，vibe coding而来


## 环境要求

- Ruby >= 2.6.0
- OpenSSL 支持

## 安装

将此行添加到你的 Gemfile：

```ruby
gem 'wechatpay'
```

## 使用说明

### 初始化客户端

```ruby
require 'wechatpay'

# 配置参数
config = {
  mchid: '191000****',                    # 商户号
  serial: '3775B6A45ACD588826********5DD********', # 商户API证书序列号
  private_key: 'file:///path/to/apiclient_key.pem',   # 商户API私钥文件路径
  certs: {
    # 平台证书序列号 => 平台证书内容
    '7132D********93CDDF8C03BBD1F37EEDF********' => 'file:///path/to/wechatpay_cert.pem'
  }
}

# 创建客户端实例
client = WeChatPay::Builder.factory(config)
```

### API v3 使用示例

#### 查询订单

```ruby
# 通过商户订单号查询
response = client.v3.pay.transactions.out_trade_no('your_out_trade_no').get

# 通过微信支付订单号查询
response = client.v3.pay.transactions.id('wechat_transaction_id').get
```

### 加密解密

#### RSA 加密解密

```ruby
# RSA 签名
private_key = WeChatPay::Crypto::Rsa.from('file:///path/to/private_key.pem')
signature = WeChatPay::Crypto::Rsa.sign('message to sign', private_key)

# RSA 验签
public_key = WeChatPay::Crypto::Rsa.from('file:///path/to/public_key.pem', WeChatPay::Crypto::Rsa::KEY_TYPE_PUBLIC)
is_valid = WeChatPay::Crypto::Rsa.verify('original message', signature, public_key)

# RSA 加密
encrypted = WeChatPay::Crypto::Rsa.encrypt('sensitive data', public_key)

# RSA 解密
decrypted = WeChatPay::Crypto::Rsa.decrypt(encrypted, private_key)
```

#### AES 加密解密

```ruby
# AES-GCM 加密
key = '32-byte-secret-key-for-aes-256!!'
iv = '16-byte-iv-12345'
aad = 'additional-auth-data'
plaintext = 'sensitive information'

encrypted = WeChatPay::Crypto::AesGcm.encrypt(plaintext, key, iv, aad)

# AES-GCM 解密
decrypted = WeChatPay::Crypto::AesGcm.decrypt(encrypted, key, iv, aad)
```

### 回调通知处理

```ruby
# 在你的 webhook 控制器中
def wechat_notify
  # 获取请求头
  timestamp = request.headers['Wechatpay-Timestamp']
  nonce = request.headers['Wechatpay-Nonce']
  signature = request.headers['Wechatpay-Signature']
  serial = request.headers['Wechatpay-Serial']
  
  # 获取请求体
  body = request.raw_post
  
  # 验签
  sign_data = WeChatPay::Formatter.response(timestamp, nonce, body)
  cert = get_platform_cert_by_serial(serial)  # 你需要实现这个方法
  
  if WeChatPay::Crypto::Rsa.verify(sign_data, signature, cert)
    # 签名验证成功，处理通知数据
    notification = JSON.parse(body)
    
    # 如果有加密数据，进行解密
    if notification['resource']
      encrypted_data = notification['resource']
      decrypted = WeChatPay::Crypto::AesGcm.decrypt(
        encrypted_data['ciphertext'],
        api_v3_key,  # 你的 API v3 密钥
        encrypted_data['nonce'],
        encrypted_data['associated_data']
      )
      
      payment_data = JSON.parse(decrypted)
      # 处理支付数据...
    end
    
    render json: { code: 'SUCCESS', message: '成功' }
  else
    render json: { code: 'FAIL', message: '签名验证失败' }, status: 400
  end
end
```


#### 证书操作

```ruby
# 加载证书
cert = WeChatPay::Util::PemUtil.load_certificate('file:///path/to/cert.pem')

# 获取证书序列号
serial = WeChatPay::Util::PemUtil.get_serial_number(cert)

# 检查证书是否过期
expired = WeChatPay::Util::PemUtil.expired?(cert)
```

## 错误处理

```ruby
begin
  response = client.v3.pay.transactions.jsapi.post(body: order_data)
rescue WeChatPay::Exception::WeChatPayException => e
  puts "WeChat Pay Error: #{e.message}"
  puts "Error Code: #{e.code}" if e.code
rescue WeChatPay::Exception::InvalidArgumentException => e
  puts "Invalid Argument: #{e.message}"
end
```

### 配置参数

- `mchid` - 商户号
- `serial` - 商户 API 证书序列号
- `private_key` - 商户 API 私钥（文件路径或内容）
- `certs` - 微信支付平台证书映射（序列号 => 证书内容）
- `base_url_v2` - API v2 基础地址（可选）
- `base_url_v3` - API v3 基础地址（可选）
- `timeout` - 请求超时时间（可选）


运行测试：

```bash
bundle exec rspec
```
