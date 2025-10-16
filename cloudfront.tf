resource "aws_cloudfront_public_key" "public_key" {
  name        = "${var.project_name}-cf-public-key"
  encoded_key = file("cloudfront-public.pem")
  
  comment     = "CloudFront public key for signed URLs"
}

resource "aws_cloudfront_key_group" "key_group" {
  name  = "${var.project_name}-cf-key-group"
  items = [aws_cloudfront_public_key.public_key.id]
  comment = "Key group for CloudFront signed URLs"
}


resource "aws_cloudfront_origin_access_control" "oac" {
  name                            = "${var.project_name}-oac"
  description                       = "OAC for output S3"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "distribution" {
  enabled             = true
  price_class         = var.cf_price_class
  default_root_object = ""
  origin {
    domain_name              = aws_s3_bucket.output.bucket_regional_domain_name
    origin_id                = "S3-OutputVideos"
    origin_access_control_id = aws_cloudfront_origin_access_control.oac.id
  }

  default_cache_behavior {
    target_origin_id       = "S3-OutputVideos"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]

    

    min_ttl     = 0
    default_ttl = 3600
    max_ttl     = 86400
    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project_name}-distribution"
  }
}



